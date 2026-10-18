import '../../core/api/api_exception.dart';
import '../../core/auth/session_token_store.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:dio/dio.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:daybook_app/widgets/db/db.dart';

import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/audio/sound_service.dart';
import '../../core/api/api_client.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/network/connectivity_service.dart';
import '../../core/i18n/l10n.dart';
import '../../models/exercise.dart';
import '../../providers/learning_provider.dart';
import '../../providers/gamification_provider.dart';
import '../../providers/pro_provider.dart';
import '../../providers/practice_provider.dart';
import '../../widgets/lesson/challenge.dart';
import '../../widgets/media/duo_image.dart';
import '../../core/config/app_config.dart';
import '../../widgets/lesson/lesson_footer.dart';
import '../../widgets/lesson/lesson_header.dart';
import '../../widgets/lesson/question_bubble.dart';
import '../../widgets/lesson/slow_audio_button.dart';
import '../../widgets/lesson/word_bank.dart';
import '../../widgets/lesson/out_of_hearts_screen.dart';
import 'exercises/fill_blank.dart';
import 'exercises/listening.dart';
import 'exercises/matching.dart';
import 'exercises/speak.dart';
import '../../features/hear_it/clip_models.dart';
import '../../features/hear_it/clip_player.dart';
import '../../features/hear_it/hear_it_button.dart';
import 'exercises/true_false.dart';
import '../pro/daily_limit_screen.dart';

/// Exercise runner — matches React pages/learning/Lesson.jsx flow.
class ExerciseScreen extends StatefulWidget {
  final String lessonId;
  final String? lessonTitle;
  final String? unitTitle;
  final bool legendary;

  const ExerciseScreen({
    super.key,
    required this.lessonId,
    this.lessonTitle,
    this.unitTitle,
    this.legendary = false,
  });

  @override
  State<ExerciseScreen> createState() => _ExerciseScreenState();
}

class _ExerciseScreenState extends State<ExerciseScreen> {
  List<Exercise> _exercises = [];
  int _index = 0;
  int _correct = 0;
  int _combo = 0;
  int _bestCombo = 0;
  int _hearts = 5;
  // Null means the admin cap has not been confirmed yet.
  // Never present a fallback of 5 as if it were a saved admin rule.
  int? _heartsMax;
  bool _heartsUnlimited = false;
  Future<void> _heartWriteQueue = Future<void>.value();
  String? _selected;
  List<int> _wordBankAnswer = [];
  bool? _lastCorrect;
  bool _loading = true;
  bool _limitReached = false; // free plan: today's lesson is used up
  bool _submitting = false;
  bool _error = false;
  final AudioPlayer _audio = AudioPlayer();
  Future<void> _attemptWrite = Future<void>.value();
  // The same complete recorded voice packs served to the React lesson player.
  List<Map<String, dynamic>> _voiceLanguages = [];
  final Map<String, String> _voiceSelection = {};

  Future<void> _loadRecordedVoices() async {
    final api = context.read<ApiClient>();
    try {
      final r = await Dio().get('https://erydu.com/course-voices/catalog.json');
      final root = Map<String, dynamic>.from(r.data as Map);
      if (root['schema_version'] != 1) return;
      final languages = <Map<String, dynamic>>[];
      for (final raw in (root['languages'] as List? ?? [])) {
        final lang = Map<String, dynamic>.from(raw as Map);
        final variants = (lang['variants'] as List? ?? [])
            .map((v) => Map<String, dynamic>.from(v as Map))
            .where((v) =>
                v['complete'] == true &&
                v['base_url']?.toString().startsWith(
                        'https://realtime.erydu.com/media/audio/') ==
                    true)
            .toList();
        if (variants.isNotEmpty) {
          lang['variants'] = variants;
          languages.add(lang);
        }
      }
      final prefs = await SharedPreferences.getInstance();
      Map<String, dynamic> accountSettings = {};
      if ((SessionTokenStore.instance.token ?? '').isNotEmpty) {
        try {
          final settings = await api.get('/settings');
          if (settings.data is Map) {
            accountSettings = Map<String, dynamic>.from(settings.data as Map);
          }
        } catch (e) {
          debugPrint('Could not sync course voice preferences: $e');
        }
      }
      if (!mounted) return;
      setState(() {
        _voiceLanguages = languages;
        for (final lang in languages) {
          final locale = lang['locale'].toString();
          final variants =
              (lang['variants'] as List).cast<Map<String, dynamic>>();
          final accountVoice =
              accountSettings['course_voice_$locale']?.toString();
          final candidate =
              accountVoice ?? prefs.getString('course-voice:$locale');
          _voiceSelection[locale] = variants.any((v) => v['id'] == candidate)
              ? candidate!
              : lang['default_variant']?.toString() ?? '';
        }
      });
    } catch (e) {
      debugPrint('Course voice catalog unavailable: $e');
    }
  }

  Map<String, dynamic>? _voiceForUrl(String? url) {
    if (url == null || url.isEmpty) return null;
    for (final lang in _voiceLanguages) {
      final bases = [
        for (final raw in lang['variants'] as List)
          (raw as Map)['base_url']?.toString() ?? '',
        ...((lang['source_base_urls'] as List?) ?? []).map((v) => v.toString()),
      ];
      for (final base in bases) {
        final uri = Uri.tryParse(base);
        if (uri?.scheme != 'https' ||
            uri?.host != 'realtime.erydu.com' ||
            !(uri?.path.startsWith('/media/audio/') ?? false) ||
            !base.endsWith('/')) {
          continue;
        }
        if (!url.startsWith(base)) continue;
        final file = url.substring(base.length);
        if (!RegExp(r'^[a-f0-9]{64}\.mp3$').hasMatch(file)) continue;
        final key = file.substring(0, 64);
        final voices = (lang['variants'] as List)
            .cast<Map<String, dynamic>>()
            .where((v) => (v['recording_keys'] as List? ?? []).contains(key))
            .toList();
        if (voices.isNotEmpty) {
          return {
            'locale': lang['locale'],
            'key': key,
            'voices': voices,
            'default': lang['default_variant']
          };
        }
      }
    }
    return null;
  }

  String _resolveRecordedVoice(String url) {
    final pack = _voiceForUrl(url);
    if (pack == null) return url;
    final voices = pack['voices'] as List<Map<String, dynamic>>;
    final chosen = _voiceSelection[pack['locale'].toString()];
    final voice = voices.firstWhere((v) => v['id'] == chosen,
        orElse: () => voices.firstWhere((v) => v['id'] == pack['default'],
            orElse: () => voices.first));
    return '${voice['base_url']}${pack['key']}.mp3';
  }

  String? _optionUrl(Exercise ex, int index) {
    final rows = ex.metadata['option_audio'];
    final language = ex.metadata['lang']?.toString();
    final options = ex.options;
    if (rows is! List ||
        options == null ||
        language == null ||
        index < 0 ||
        index >= options.length) {
      return null;
    }
    final text = options[index].trim();
    final matches = rows.where((row) {
      if (row is! Map || row['reviewed'] != true || row['lang'] != language) {
        return false;
      }
      final url = row['audio_url']?.toString() ?? '';
      return row['text']?.toString().trim() == text &&
          (url.startsWith('https://') || url.startsWith('file://')) &&
          RegExp(r'\.(mp3|wav|ogg|m4a|webm)$', caseSensitive: false)
              .hasMatch(Uri.tryParse(url)?.path ?? '');
    }).toList();
    return matches.length == 1
        ? (matches.single as Map)['audio_url'].toString()
        : null;
  }

  void _playOptionRecording(Exercise ex, int index) {
    if (!_hasReviewedOptionAudio(ex)) return;
    final url = _optionUrl(ex, index);
    if (url == null) return;
    _playExerciseAudio(url, 1.0).catchError(
        (Object error) => debugPrint('Option recording unavailable: $error'));
  }

  bool _hasReviewedOptionAudio(Exercise ex) {
    final options = ex.options;
    if (options == null || options.isEmpty) return false;
    final matching = _typeOf(ex) == 'matching';
    return List.generate(options.length, (i) => i)
        .every((i) => (matching && i.isOdd) || _optionUrl(ex, i) != null);
  }

  Widget _voicePicker(Exercise ex) {
    final source =
        _hasReviewedOptionAudio(ex) ? _optionUrl(ex, 0) : ex.audioUrl;
    Map<String, dynamic>? pack = _voiceForUrl(source);
    if (pack == null) {
      final locale = ex.metadata['lang']?.toString();
      for (final language in _voiceLanguages) {
        if (language['locale'] == locale) {
          pack = {
            'locale': locale,
            'voices': (language['variants'] as List)
                .cast<Map<String, dynamic>>()
                .where((voice) =>
                    !((language['primary_only_lesson_prefixes'] as List?) ?? [])
                        .any((prefix) =>
                            widget.lessonId == prefix ||
                            widget.lessonId.startsWith('$prefix-')) ||
                    voice['id'] == language['default_variant'])
                .toList(),
            'default': language['default_variant']
          };
          break;
        }
      }
    }
    if (pack == null) return const SizedBox.shrink();
    final voices = pack['voices'] as List<Map<String, dynamic>>;
    if (voices.length < 2) return const SizedBox.shrink();
    final locale = pack['locale'].toString();
    final selected = _voiceSelection[locale];
    final current = voices.any((v) => v['id'] == selected)
        ? selected
        : voices.first['id'].toString();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(LucideIcons.volume2, size: 17),
        const SizedBox(width: 8),
        Text(Localizations.localeOf(context).languageCode == 'ar'
            ? 'الصوت'
            : context.t('chat.voice')),
        const SizedBox(width: 8),
        DropdownButton<String>(
          value: current,
          items: [
            for (final v in voices)
              DropdownMenuItem<String>(
                  value: v['id'].toString(), child: Text(v['name'].toString()))
          ],
          onChanged: (next) async {
            if (next == null) return;
            final api = context.read<ApiClient>();
            await _audio.stop();
            setState(() => _voiceSelection[locale] = next);
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString('course-voice:$locale', next);
            if ((SessionTokenStore.instance.token ?? '').isNotEmpty) {
              try {
                await api.post('/settings', data: {
                  'key': 'course_voice_$locale',
                  'value': next,
                });
              } catch (e) {
                debugPrint('Voice preference saved locally only: $e');
              }
            }
          },
        ),
      ]),
    );
  }

  // The admin Lesson Studio saves some types under older names; render them
  // with the same widgets ('match' = 'matching', 'speaking' = 'speak').
  static const _typeAliases = {'match': 'matching', 'speaking': 'speak'};
  String _typeOf(Exercise ex) {
    final t = ex.type.toLowerCase();
    return _typeAliases[t] ?? t;
  }

  @override
  void dispose() {
    _audio.dispose();
    super.dispose();
  }

  Future<void> _playExerciseAudio(String url, double rate) async {
    final source = _resolveRecordedVoice(url);
    final full = source.startsWith('file://')
        ? source
        : AppConfig.resolveAssetUrl(source) ?? source;
    try {
      // Switching voices/questions stops the previous recording first.
      await _audio.stop();
      if (full.startsWith('file://')) {
        await _audio.setFilePath(Uri.parse(full).toFilePath());
      } else {
        await _audio.setUrl(full);
      }
      await _audio.setSpeed(rate);
      await _audio.play();
    } catch (error) {
      debugPrint('Lesson audio playback failed: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(Localizations.localeOf(context).languageCode == 'ar'
                  ? 'التسجيل الصوتي غير متاح الآن. حاول مرة أخرى.'
                  : context.t('ui.recording_unavailable_please_try_again'))),
        );
      }
      rethrow;
    }
  }

  // The ONE place a wrong answer is recorded (feeds the Mistakes list and
  // pulls the exercise's words forward in the review queue). Fire-and-forget.
  void _recordMistake(Exercise ex, String userAnswer) {
    context.read<PracticeProvider>().recordMistake(
          exerciseId: ex.id,
          lessonId: ex.lessonId.isNotEmpty ? ex.lessonId : widget.lessonId,
          userAnswer: userAnswer,
          correctAnswer: ex.correctAnswer,
        );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _load();
      _loadRecordedVoices();
    });
  }

  // Keep a last-known admin limit for offline lessons, scoped to the
  // authenticated account. The server remains authoritative on every
  // successful sync; these cached values do not award or refill hearts.
  String? _heartLimitCacheKey() {
    final id = context.read<AuthProvider>().user?.id;
    return id != null && id > 0 ? 'learning_hearts_max_v1:$id' : null;
  }

  Future<int?> _cachedHeartLimit() async {
    final key = _heartLimitCacheKey();
    if (key == null) return null;
    try {
      final max = (await SharedPreferences.getInstance()).getInt(key);
      return max != null && max >= 1 && max <= 99 ? max : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> _rememberHeartLimit(int max) async {
    if (max < 1 || max > 99) return;
    final key = _heartLimitCacheKey();
    if (key == null) return;
    try {
      await (await SharedPreferences.getInstance()).setInt(key, max);
    } catch (e) {
      debugPrint('Could not save offline heart limit: $e');
    }
  }

  String? _localAttemptKey() {
    final userId = context.read<AuthProvider>().user?.id;
    if (userId == null || userId <= 0) return null;
    return 'language_attempt_v1:$userId:${widget.lessonId}';
  }

  Future<void> _load() async {
    try {
      final lp = context.read<LearningProvider>();
      final api = context.read<ApiClient>();
      final connectivity = context.read<ConnectivityService>();
      final isPro = context.read<ProProvider>().isPro;
      await lp.loadProgress();
      if (!mounted) return;

      final list = await lp.loadExercises(widget.lessonId, force: true);
      if (lp.dailyLimitHit) {
        if (mounted) {
          setState(() {
            _loading = false;
            _limitReached = true;
          });
        }
        return;
      }

      if (!mounted) return;
      // The admin-configured maximum is *not* 5 by default. Start with
      // verified progress/summary data and an account-scoped offline cap.
      // Then attempt the authoritative endpoint even if the connectivity
      // probe is still settling after launch.
      final summary = context.read<GamificationProvider>().summary;
      int? heartsMax = lp.progress?.heartsMax ?? summary?.maxHearts;
      if (heartsMax != null && (heartsMax < 1 || heartsMax > 99)) {
        heartsMax = null;
      }
      int heartsNow = lp.progress?.hearts ?? summary?.hearts ?? 5;
      heartsMax ??= await _cachedHeartLimit();
      var unlimited = isPro;
      if (!mounted) return;
      try {
        if (!connectivity.isOnline) throw ApiException('Offline');
        final r = await api
            .get('/learning/progress/hearts')
            .timeout(const Duration(seconds: 5));
        final d = r.data is Map
            ? Map<String, dynamic>.from(r.data as Map)
            : <String, dynamic>{};
        final serverMax = (d['hearts_max'] as num?)?.toInt();
        if (serverMax == null || serverMax < 1 || serverMax > 99) {
          throw const FormatException('Missing/invalid server hearts_max');
        }
        heartsMax = serverMax;
        heartsNow = (d['hearts'] as num?)?.toInt() ?? heartsNow;
        unlimited = unlimited || d['hearts_refill_minutes'] == 0;
        await _rememberHeartLimit(serverMax);
      } catch (e) {
        // An offline or temporary API error must not masquerade as 5/5.
        debugPrint('Lesson hearts API unavailable; using last-known cap: $e');
      }
      if (heartsMax != null) {
        heartsNow = heartsNow.clamp(0, heartsMax);
      }

      if (!mounted) return;
      // Resume from an account-scoped local snapshot while offline. A newer
      // server attempt wins when it has advanced further than the device.
      int resumeAt = 0;
      int resumeCorrect = 0;
      if (!widget.legendary && list.isNotEmpty) {
        final key = _localAttemptKey();
        if (key != null) {
          try {
            final saved =
                (await SharedPreferences.getInstance()).getString(key);
            if (saved != null) {
              final local = jsonDecode(saved) as Map;
              final done = local['completed'] == true;
              final at = (local['current_exercise'] as num?)?.toInt() ?? 0;
              if (!done && at > 0 && at < list.length) {
                resumeAt = at;
                resumeCorrect = (local['correct_count'] as num?)?.toInt() ?? 0;
              }
            }
          } catch (error) {
            debugPrint('Offline attempt restore failed: $error');
          }
        }
        if (connectivity.isOnline) {
          try {
            final r = await api
                .get('/learning/progress/attempt/${widget.lessonId}')
                .timeout(const Duration(seconds: 5));
            final a = r.data is Map
                ? Map<String, dynamic>.from(r.data as Map)
                : <String, dynamic>{};
            final done = a['completed'] == 1 || a['completed'] == true;
            final at = (a['current_exercise'] as num?)?.toInt() ?? 0;
            if (a['exists'] == true &&
                !done &&
                at > resumeAt &&
                at < list.length) {
              resumeAt = at;
              resumeCorrect = (a['correct_count'] as num?)?.toInt() ?? 0;
            }
          } catch (error) {
            debugPrint('Using locally saved attempt: $error');
          }
        }
      }

      if (!mounted) return;
      if (resumeAt > 0) {
        final restart = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (dialogContext) => AlertDialog(
            title: Text(context.t('ui.continue_your_lesson')),
            content: Text(context.t(
                'ui.your_answers_are_saved_through_question_you_can_continue_at_question',
                {
                  'v0': (resumeAt).toString(),
                  'v1': (resumeAt + 1).toString()
                })),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(context.t('ui.restart_from_beginning')),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(context.t('auto.continue_lesson')),
              ),
            ],
          ),
        );
        if (!mounted) return;
        if (restart == true) {
          // Also resets the on-device attempt while offline. The backend
          // update is queued and replayed on the next connection.
          await _saveAttempt(0);
          resumeAt = 0;
          resumeCorrect = 0;
        }
      }
      if (!mounted) return;
      setState(() {
        _exercises = list;
        _loading = false;
        _error = list.isEmpty;
        _hearts = heartsNow;
        _heartsMax = heartsMax;
        _heartsUnlimited = unlimited;
        _index = resumeAt;
        _correct = resumeCorrect;
      });
    } catch (e) {
      debugPrint('exercise load error: $e');
      if (mounted) {
        setState(() {
          _loading = false;
          _error = true;
        });
      }
    }
  }

  /// The admin-configured backend owns hearts, including Pro/unlimited hearts.
  /// Never subtract from Flutter state independently of the server.
  Future<void> _spendHeart() {
    if (widget.legendary) return Future<void>.value();
    final api = context.read<ApiClient>();
    _heartWriteQueue = _heartWriteQueue.then((_) async {
      try {
        final r = await api.post('/learning/progress/hearts/lose',
            data: {'amount': 1}).timeout(const Duration(seconds: 8));
        if (!mounted) return;
        final state = Map<String, dynamic>.from(r.data as Map);
        setState(() {
          _heartsMax = (state['hearts_max'] as num?)?.toInt() ?? _heartsMax;
          _hearts = (state['hearts'] as num?)?.toInt() ?? _hearts;
          if (state['hearts_refill_minutes'] == 0) _heartsUnlimited = true;
        });
      } catch (error) {
        debugPrint('Could not save heart loss: $error');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(
                context.t('ui.could_not_update_hearts_check_your_connection')),
          ));
        }
      }
    });
    return _heartWriteQueue;
  }

  // ── Submit answer ─────────────────────────────────────────────────────
  Future<void> _submit() async {
    final ex = _exercises[_index];
    final isWordOrder = _typeOf(ex) == 'word-order';

    if (isWordOrder) {
      if (_wordBankAnswer.isEmpty || _submitting) return;
    } else {
      if (_selected == null || _submitting) return;
    }

    setState(() => _submitting = true);

    // Build the string to submit
    final String answer;
    if (isWordOrder) {
      // Space-separated languages (English, Spanish...) keep the spaces; Chinese has none.
      final sep = ex.correctAnswer.contains(' ') ? ' ' : '';
      answer = _wordBankAnswer.map((i) => ex.options![i]).join(sep);
    } else {
      answer = _selected!;
    }

    final lp = context.read<LearningProvider>();
    final res = await lp.submitAnswer(ex.id, answer,
        correctAnswer: ex.correctAnswer, type: ex.type, metadata: ex.metadata);
    if (!mounted) return;

    final correct = res?['correct'] == true;
    if (!correct) _recordMistake(ex, answer);

    setState(() {
      _lastCorrect = correct;
      if (correct) {
        _correct++;
        _combo++;
        if (_combo > _bestCombo) _bestCombo = _combo;
      } else {
        _combo = 0;
      }
      _submitting = false;
    });

    if (correct) {
      sfx('correct');
      if (_combo >= 3) {
        await Future.delayed(const Duration(milliseconds: 180));
        sfx('combo');
      }
    } else {
      sfx('wrong');
      await _spendHeart();
      if (!mounted) return;
      if (!_heartsUnlimited && _hearts <= 0) {
        await Future.delayed(const Duration(milliseconds: 200));
        sfx('heart_lost');
      }
    }
  }

  // ── Self-graded exercises (speak) report here ─────────────────────────
  Future<void> _onSelfGraded(bool correct) async {
    if (!mounted || _lastCorrect != null) return;
    final ex = _exercises[_index];
    if (!correct) _recordMistake(ex, '');
    setState(() {
      _lastCorrect = correct;
      if (correct) {
        _correct++;
        _combo++;
        if (_combo > _bestCombo) _bestCombo = _combo;
      } else {
        _combo = 0;
      }
    });
    sfx(correct ? 'correct' : 'wrong');
    if (!correct) await _spendHeart();
  }

  // ── Footer tap — Check / Continue / Got it ────────────────────────────
  Future<void> _onFooterTap() async {
    if (_lastCorrect == null) {
      await _submit();
      return;
    }

    if (_lastCorrect == true) {
      // Advance
      if (!_heartsUnlimited && _hearts <= 0) {
        _showOutOfHeartsDialog();
        return;
      }
      if (_index < _exercises.length - 1) {
        setState(() {
          _index++;
          _selected = null;
          _wordBankAnswer = [];
          _lastCorrect = null;
        });
        _saveAttempt(_index);
      } else {
        await _finish();
      }
      return;
    }

    // Wrong — reset for retry (unless out of hearts)
    if (!_heartsUnlimited && _hearts <= 0) {
      _showOutOfHeartsDialog();
      return;
    }
    setState(() {
      _selected = null;
      _wordBankAnswer = [];
      _lastCorrect = null;
    });
  }

  Future<void> _showOutOfHeartsDialog() async {
    // ── Fetch the admin-configured rules from the backend ──
    int heartsMax = _heartsMax ?? 0;
    int refillMinutes = 0;
    int refillAmount = 1;
    int refillCostXp = 0;
    DateTime? nextRefillAt;

    try {
      final api = context.read<ApiClient>();
      final r = await api.get('/learning/progress/hearts');
      final d = r.data is Map
          ? Map<String, dynamic>.from(r.data as Map)
          : <String, dynamic>{};
      heartsMax = (d['hearts_max'] as num?)?.toInt() ?? heartsMax;
      if (heartsMax >= 1 && heartsMax <= 99) {
        await _rememberHeartLimit(heartsMax);
      }
      if (d['hearts_refill_minutes'] == 0) {
        if (mounted) setState(() => _heartsUnlimited = true);
        return;
      }
      if (mounted) {
        setState(() {
          _heartsMax = heartsMax;
          _hearts = (d['hearts'] as num?)?.toInt() ?? _hearts;
        });
      }
      refillMinutes = (d['hearts_refill_minutes'] as num?)?.toInt() ?? 0;
      refillAmount = (d['hearts_refill_amount'] as num?)?.toInt() ?? 1;
      refillCostXp = (d['hearts_refill_cost_xp'] as num?)?.toInt() ?? 0;
      final rawRefill = d['nextRefillAt'];
      if (rawRefill is num) {
        nextRefillAt = DateTime.fromMillisecondsSinceEpoch(rawRefill.toInt());
      } else if (rawRefill is String) {
        nextRefillAt = DateTime.tryParse(rawRefill);
      }
      debugPrint('hearts rules: max=$heartsMax cost=$refillCostXp '
          'min=$refillMinutes amount=$refillAmount next=$nextRefillAt');
    } catch (e) {
      debugPrint('hearts state fetch failed: $e');
    }

    if (!mounted) return;

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => OutOfHeartsScreen(
          correctCount: _correct,
          heartsMax: heartsMax,
          refillCostXp: refillCostXp, // 0 = paid refill hidden (admin rule)
          refillMinutes: refillMinutes,
          refillAmount: refillAmount,
          nextRefillAt: nextRefillAt,
          onRefill: () async {
            try {
              final api = context.read<ApiClient>();
              final r = await api.post('/learning/progress/hearts/refill');
              final d = r.data is Map
                  ? Map<String, dynamic>.from(r.data as Map)
                  : <String, dynamic>{};
              if (!mounted) return;

              // Admin disabled instant refill — hearts regen on a timer
              if (d['disabled'] == true) {
                _snack(d['message']?.toString() ??
                    context.t('auto.hearts_refill_automatically_over_time'));
                return;
              }

              // Not enough XP for the admin-set cost
              if (d['insufficientXp'] == true) {
                _snack(d['message']?.toString() ??
                    context.t('auto.not_enough_xp_to_refill'));
                return;
              }

              // Success — hearts restored
              final newHearts = (d['hearts'] as num?)?.toInt() ?? heartsMax;
              if (!mounted) return;
              setState(() {
                _hearts = newHearts;
                _selected = null;
                _wordBankAnswer = [];
                _lastCorrect = null;
              });
              Navigator.of(context).pop();
            } catch (e) {
              debugPrint('refill error: $e');
              _snack(context.t('auto.could_not_refill'));
            }
          },
          onQuit: () => Navigator.of(context).pop(),
        ),
      ),
    );
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  // ── Finish / legendary ────────────────────────────────────────────────
  /// Remembers where the learner is, so leaving and coming back continues
  /// from the same question. Best effort: never blocks or breaks the lesson.
  Future<void> _saveAttempt(int nextIndex, {bool completed = false}) {
    if (widget.legendary) return Future<void>.value();
    final correctCount = _correct;
    final provider = context.read<LearningProvider>();
    final key = _localAttemptKey();
    final lessonId = widget.lessonId;
    // Serialize local snapshots and queued writes across fast answer taps.
    _attemptWrite = _attemptWrite.then((_) async {
      try {
        if (key != null) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(
              key,
              jsonEncode({
                'current_exercise': nextIndex,
                'correct_count': correctCount,
                'completed': completed,
              }));
        }
        await provider.saveLessonAttempt(lessonId, nextIndex, correctCount,
            completed: completed);
      } catch (error) {
        debugPrint('Lesson attempt save failed: $error');
      }
    });
    return _attemptWrite;
  }

  Future<void> _finish() async {
    if (widget.legendary) {
      await _finishLegendary();
      return;
    }
    sfx('finish');
    await _saveAttempt(_exercises.length, completed: true);
    if (!mounted) return;
    final lp = context.read<LearningProvider>();
    final result = await lp.completeLesson(widget.lessonId);
    if (!mounted) return;
    // The dashboard streak/XP strip reads GamificationProvider, not
    // LearningProvider. Refresh it after a confirmed server completion.
    // Offline completions remain pending and must not inflate the streak.
    if (result != null && result['offline_pending'] != true) {
      await context.read<GamificationProvider>().loadSummary(force: true);
      if (!mounted) return;
    }

    final serverXp = (result?['xpGain'] as num?)?.toInt() ?? 0;
    final leveledUp = result?['leveledUp'] == true;
    final levelBefore = (result?['levelBefore'] as num?)?.toInt() ?? 1;
    final levelAfter = (result?['levelAfter'] as num?)?.toInt() ?? 1;
    final newAchievements =
        (result?['newAchievements'] as List?)?.cast<Map<String, dynamic>>() ??
            [];

    Navigator.pushReplacementNamed(context, '/result', arguments: {
      'lessonId': widget.lessonId,
      'xpEarned': serverXp,
      'offlinePending': result?['offline_pending'] == true,
      'correctCount': _correct,
      'totalCount': _exercises.length,
      'lessonTitle': widget.lessonTitle ?? context.t('auto.lesson'),
      'unitTitle': widget.unitTitle,
      'bestCombo': _bestCombo,
      'leveledUp': leveledUp,
      'levelBefore': levelBefore,
      'levelAfter': levelAfter,
      'newAchievements': newAchievements,
    });
  }

  Future<void> _finishLegendary() async {
    final score =
        _exercises.isEmpty ? 0 : ((_correct / _exercises.length) * 100).round();
    final passed = score == 100;

    if (passed) {
      sfx('level_up');
    } else {
      sfx('wrong');
    }

    final pp = context.read<PracticeProvider>();
    await pp.completeLegendary(widget.lessonId, score);
    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(passed
            ? context.t('auto.legendary_2')
            : context.t('auto.not_quite')),
        content: Text(
          passed
              ? context.t('auto.perfect_score_this_lesson_is_now_legendary')
              : context.t('ui.you_scored_legendary_requires_100',
                  {'v0': (score).toString()}),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
            child: Text(context.t('common.ok')),
          ),
        ],
      ),
    );
  }

  // ── Exercise body — routing per type ──────────────────────────────────
  Widget _buildExerciseBody(Exercise ex) {
    final type = _typeOf(ex);

    switch (type) {
      case 'multiple-choice':
      case 'select':
      case 'choose':
        return _challengeFrom(ex);

      case 'listening':
        return ListeningExercise(
          exercise: ex,
          selected: _selected,
          lastCorrect: _lastCorrect,
          onSelect: (v) => setState(() => _selected = v),
          onPlayAudio: (rate) => _playExerciseAudio(ex.audioUrl!, rate),
        );

      case 'fill-blank':
        return FillBlankExercise(
          exercise: ex,
          onSelect: (v) => setState(() => _selected = v),
        );

      case 'true-false':
        return TrueFalseExercise(
          exercise: ex,
          selected: _selected,
          lastCorrect: _lastCorrect,
          onSelect: (v) => setState(() => _selected = v),
        );

      case 'matching':
        return MatchingExercise(
          exercise: ex,
          onPronounce: (index) => _playOptionRecording(ex, index),
          // Match React: retry a wrong pair without spending a heart, then
          // credit the completed exercise and show Continue.
          onComplete: (_) => _onSelfGraded(true),
        );

      case 'speak':
        return SpeakExercise(
          key: ValueKey('speak-${ex.id}-${_lastCorrect == null}'),
          exercise: ex,
          onComplete: _onSelfGraded,
          // "Can't speak now": move on with no XP and no heart lost.
          onSkip: _advance,
          disabled: _lastCorrect != null,
        );

      case 'clip':
        final clip = ex.metadata['clip'];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (clip is Map)
              _ClipExercise(
                  clip: Map<String, dynamic>.from(clip),
                  revealed: _lastCorrect != null),
            const SizedBox(height: DbSpace.x4),
            _challengeFrom(ex),
          ],
        );

      case 'word-order':
        return WordBank(
          options: ex.options ?? const [],
          answer: _wordBankAnswer,
          onChange: (v) => setState(() => _wordBankAnswer = v),
          status: _lastCorrect,
          disabled: _lastCorrect != null || _submitting,
        );

      default:
        return _challengeFrom(ex);
    }
  }

  Challenge _challengeFrom(Exercise ex) {
    final opts = ex.options ?? const <String>[];
    final challengeOpts = <ChallengeOption>[];
    for (var i = 0; i < opts.length; i++) {
      challengeOpts.add(ChallengeOption(id: '$i', text: opts[i]));
    }

    // Find selected index by text match
    String? selId;
    if (_selected != null) {
      final idx = opts.indexOf(_selected!);
      if (idx >= 0) selId = '$idx';
    }

    return Challenge(
      options: challengeOpts,
      selectedId: selId,
      status: _lastCorrect,
      onSelect: (id) {
        final idx = int.tryParse(id);
        if (idx != null && idx < opts.length) {
          setState(() => _selected = opts[idx]);
        }
      },
      disabled: _lastCorrect != null || _submitting,
      illustrate: RegExp(r'^eng-a1-u\d{2}-l[1-8]$').hasMatch(widget.lessonId),
      onPronounce: (i) => _playOptionRecording(ex, i),
    );
  }

  void _advance() {
    if (!mounted) return;
    if (_index < _exercises.length - 1) {
      setState(() {
        _index++;
        _selected = null;
        _wordBankAnswer = [];
        _lastCorrect = null;
      });
    } else {
      _finish();
    }
  }

  // ── Footer disabled logic ─────────────────────────────────────────────
  bool _footerDisabled(Exercise ex) {
    if (_submitting) return true;
    if (_lastCorrect != null) return false;

    final isWordOrder = _typeOf(ex) == 'word-order';
    if (isWordOrder) return _wordBankAnswer.isEmpty;

    // Matching grades itself; Continue appears once all pairs are matched.
    if (_typeOf(ex) == 'matching') return true;
    // Speak grades itself; Continue appears once it reports.
    if (_typeOf(ex) == 'speak') return true;

    return _selected == null;
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);

    if (_limitReached) return const DailyLimitScreen();

    if (_loading) {
      return Scaffold(
        backgroundColor: c.bg,
        body: const Padding(
          padding: EdgeInsets.all(DbSpace.x5),
          child: Column(
            children: [
              SizedBox(height: DbSpace.x8),
              DbCourseCardSkeleton(),
              SizedBox(height: DbSpace.x4),
              DbCourseCardSkeleton(),
            ],
          ),
        ),
      );
    }

    if (_error || _exercises.isEmpty) {
      return Scaffold(
        backgroundColor: c.bg,
        body: SafeArea(
          child: DbEmptyState(
            icon: LucideIcons.inbox,
            title: context.t('learn.noExercises'),
            actionLabel: context.t('auto.go_back'),
            onAction: () => Navigator.pop(context),
          ),
        ),
      );
    }

    final ex = _exercises[_index];
    final isMatching = _typeOf(ex) == 'matching';
    final isLast = _index == _exercises.length - 1;
    final percent =
        ((_index + (_lastCorrect == true ? 1 : 0)) / _exercises.length) * 100;

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // ── Header ──
            LessonHeader(
              heartsMax: _heartsMax,
              hearts: _hearts,
              percentage: percent,
              onClose: () {
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text(context.t('auto.quit_lesson')),
                    content: Text(
                      context.t(
                          'ui.your_completed_answers_are_saved_you_can_continue_this_lesson_later'),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: Text(context.t('auto.stay')),
                      ),
                      TextButton(
                        onPressed: () async {
                          Navigator.pop(ctx);
                          await _saveAttempt(
                              _index + (_lastCorrect == true ? 1 : 0));
                          if (mounted) Navigator.of(this.context).pop();
                        },
                        child: Text(context.t('auto.quit')),
                      ),
                    ],
                  ),
                );
              },
            ),

            // ── Body ──
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 900;
                  return SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      wide ? 40 : 20,
                      4,
                      wide ? 40 : 20,
                      24,
                    ),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 720),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Question bubble (hidden for matching + word order)
                            if (!isMatching && _typeOf(ex) != 'word-order')
                              QuestionBubble(
                                  question: ex.question, status: _lastCorrect),

                            // Recorded language voice variant, shared with React.
                            _voicePicker(ex),

                            // Optional question image.
                            if (ex.imageUrl != null && ex.imageUrl!.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 16),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(16),
                                  child: DuoImage(
                                      src: ex.imageUrl,
                                      height: 190,
                                      fit: BoxFit.cover),
                                ),
                              ),

                            // Optional audio (Play / Slow)
                            if (ex.audioUrl != null && ex.audioUrl!.isNotEmpty)
                              SlowAudioButton(
                                onPlay: (rate) async {
                                  try {
                                    sfx('tap');
                                    await _playExerciseAudio(
                                        ex.audioUrl!, rate);
                                  } catch (e) {
                                    debugPrint('exercise audio failed: $e');
                                  }
                                },
                              ),

                            // Body
                            _buildExerciseBody(ex),

                            // "Hear it" chips for the words this exercise practises.
                            if (_lastCorrect != null &&
                                ex.metadata['words'] is List) ...[
                              const SizedBox(height: DbSpace.x4),
                              Wrap(
                                alignment: WrapAlignment.center,
                                spacing: DbSpace.x2,
                                runSpacing: DbSpace.x2,
                                children: [
                                  for (final w
                                      in (ex.metadata['words'] as List).take(4))
                                    HearItButton(
                                      word: w.toString(),
                                      lang: (ex.metadata['clip'] is Map
                                              ? (ex.metadata['clip']
                                                      as Map)['lang']
                                                  ?.toString()
                                              : null) ??
                                          context
                                              .read<LearningProvider>()
                                              .learningLang,
                                    ),
                                ],
                              ),
                            ],

                            // Hint
                            if (ex.hint != null &&
                                _lastCorrect == null &&
                                !widget.legendary) ...[
                              const SizedBox(height: DbSpace.x5),
                              Container(
                                padding: const EdgeInsets.all(DbSpace.x3 + 2),
                                decoration: BoxDecoration(
                                  color: c.warning.withValues(alpha: 0.12),
                                  borderRadius: DbRadius.rXl,
                                  border: Border.all(
                                    color: c.warning.withValues(alpha: 0.4),
                                    width: 2,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Text('💡',
                                        style: TextStyle(fontSize: 20)),
                                    const SizedBox(width: DbSpace.x2 + 2),
                                    Expanded(
                                      child: Text(
                                        ex.hint!,
                                        style:
                                            DbType.body.copyWith(color: c.text),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],

                            const SizedBox(height: 16),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // ── Footer ──
            if (!isMatching || _lastCorrect != null)
              LessonFooter(
                onCheck: _onFooterTap,
                status: _lastCorrect,
                correctAnswer: isMatching ? null : ex.correctAnswer,
                disabled: _footerDisabled(ex),
                isLast: isLast,
              ),
          ],
        ),
      ),
    );
  }
}

/// "Video clip" exercise body: plays the stored real-speech clip
/// (metadata.clip snapshot); the line is revealed after answering.
class _ClipExercise extends StatefulWidget {
  const _ClipExercise({required this.clip, required this.revealed});
  final Map<String, dynamic> clip;
  final bool revealed;

  @override
  State<_ClipExercise> createState() => _ClipExerciseState();
}

class _ClipExerciseState extends State<_ClipExercise> {
  final _player = ClipPlayerController();
  bool _slow = false;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final hit = ClipHit.fromJson(widget.clip);
    final rtl = rtlLangs.contains(widget.clip['lang']?.toString());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipPlayer(
            video: hit.video,
            startMs: hit.startMs,
            endMs: hit.endMs,
            controller: _player,
            rate: _slow ? 0.75 : 1),
        const SizedBox(height: DbSpace.x2),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          OutlinedButton.icon(
              onPressed: _player.replay,
              icon: const Icon(LucideIcons.rotateCcw, size: 16),
              label: Text(context.t('hearIt.replay'))),
          const SizedBox(width: DbSpace.x2),
          OutlinedButton.icon(
            onPressed: () => setState(() => _slow = !_slow),
            icon: const Icon(LucideIcons.turtle, size: 16),
            label: const Text('0.75×'),
            style: OutlinedButton.styleFrom(
                backgroundColor: _slow ? c.info.withValues(alpha: 0.1) : null),
          ),
        ]),
        if (widget.revealed) ...[
          const SizedBox(height: DbSpace.x3),
          Text(hit.text,
              textAlign: TextAlign.center,
              textDirection: rtl ? TextDirection.rtl : null,
              style: DbType.titleLg.copyWith(color: c.text, fontSize: 18)),
          if (hit.romanization != null)
            Text(hit.romanization!,
                textAlign: TextAlign.center,
                style: DbType.body.copyWith(color: c.textMuted)),
          if (hit.translation != null)
            Text(hit.translation!,
                textAlign: TextAlign.center,
                style: DbType.body
                    .copyWith(color: c.primary, fontWeight: FontWeight.w700)),
        ],
      ],
    );
  }
}
