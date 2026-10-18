import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../core/audio/sound_service.dart';
import '../../core/i18n/l10n.dart';
import '../../widgets/db/db.dart';
import '../../features/hear_it/hear_it_button.dart';
import '../../providers/learning_provider.dart';
import '../../widgets/lesson/challenge.dart';

/// Spaced-repetition review of course vocabulary.
/// GET /learning/review/due → cards; POST /learning/review/:vocabId {correct}.
/// Mirrors React pages/learning/VocabReview.jsx.
class VocabReviewScreen extends StatelessWidget {
  const VocabReviewScreen({super.key, this.courseId});
  final String? courseId;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final title = context.t('review.words');
    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(title: Text(title == 'review.words' ? context.t('review.words') : title)),
      body: SafeArea(child: VocabReviewPanel(courseId: courseId)),
    );
  }
}

/// The review flow without a Scaffold, so the Review hub can embed it.
class VocabReviewPanel extends StatefulWidget {
  const VocabReviewPanel({super.key, this.courseId});
  final String? courseId;

  @override
  State<VocabReviewPanel> createState() => _VocabReviewPanelState();
}

class _VocabReviewPanelState extends State<VocabReviewPanel> {
  final AudioPlayer _audio = AudioPlayer();
  List<Map<String, dynamic>> _cards = [];
  int _i = 0;
  String? _selected;
  bool? _status; // null = unanswered, true/false = result
  bool _loading = true;
  int _right = 0;
  int _xp = 0;

  String _tr(String key, String fallback) {
    final v = context.t(key);
    return v == key ? fallback : v;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _audio.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final api = context.read<ApiClient>();
      final r = await api.get('/learning/review/due', queryParams: {
        if (widget.courseId != null) 'courseId': widget.courseId,
        'limit': 20,
      });
      final data = r.data is Map ? r.data as Map : const {};
      final list = (data['cards'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      if (mounted) setState(() { _cards = list; _i = 0; _loading = false; });
    } catch (e) {
      debugPrint('review load failed: $e');
      if (mounted) setState(() { _cards = []; _loading = false; });
    }
  }

  Future<void> _play(String? url) async {
    if (url == null || url.isEmpty) return;
    try {
      await _audio.setUrl(url);
      await _audio.play();
    } catch (e) {
      debugPrint('review audio failed: $e');
    }
  }

  Future<void> _check() async {
    if (_status != null) {
      setState(() { _selected = null; _status = null; _i++; });
      return;
    }
    if (_selected == null) return;
    final card = _cards[_i];
    final correct = _selected == card['correct_answer']?.toString();
    setState(() => _status = correct);
    sfx(correct ? 'correct' : 'wrong');
    try {
      final api = context.read<ApiClient>();
      final r = await api.post(
        '/learning/review/${Uri.encodeComponent(card['vocab_id'].toString())}',
        data: {'correct': correct},
      );
      final xp = (r.data is Map ? (r.data['xp'] as num?)?.toInt() : null) ?? 0;
      if (mounted) setState(() { if (correct) _right++; _xp += xp; });
    } catch (_) {
      if (mounted && correct) setState(() => _right++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);

    if (_loading) {
      return const DbPageShimmer(rows: 3);
    }

    if (_cards.isEmpty || _i >= _cards.length) {
      final done = _cards.isNotEmpty;
      return DbEmptyState(
        icon: LucideIcons.checkCircle,
        title: done
            ? _tr('review.sessionDone', 'Review complete')
            : _tr('review.nothingDue', 'Nothing to review right now'),
        body: done
            ? context.t('ui.xp_9b62b7', {'v0': (_right).toString(), 'v1': (_cards.length).toString(), 'v3': (_xp).toString()})
            : _tr('review.nothingDueHint',
                'Words you learn in lessons come back here when it is time to practise them.'),
      );
    }

    final card = _cards[_i];
    final listening = card['mode'] == 'listening';
    final options = (card['options'] as List? ?? []).map((e) => e.toString()).toList();
    final selId = _selected == null ? null : '${options.indexOf(_selected!)}';

    return SingleChildScrollView(
      padding: const EdgeInsets.all(DbSpace.x5),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                Icon(LucideIcons.rotateCcw, size: 14, color: c.textMuted),
                const SizedBox(width: DbSpace.x2),
                Text(_tr('review.words', 'Word review'), style: DbType.label.copyWith(color: c.textMuted)),
                const Spacer(),
                Text('${_i + 1} / ${_cards.length}', style: DbType.label.copyWith(color: c.textMuted)),
              ]),
              const SizedBox(height: DbSpace.x3),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: _i / _cards.length,
                  minHeight: 8,
                  backgroundColor: c.surfaceAlt,
                  color: c.success,
                ),
              ),
              const SizedBox(height: DbSpace.x6),
              if (listening) ...[
                Text(_tr('review.listenPick', 'Listen and pick the word'),
                    textAlign: TextAlign.center, style: DbType.titleLg.copyWith(color: c.text)),
                const SizedBox(height: DbSpace.x3),
                Center(
                  child: IconButton.filledTonal(
                    iconSize: 36,
                    onPressed: () => _play(card['audio_url']?.toString()),
                    icon: const Icon(LucideIcons.volume2),
                  ),
                ),
              ] else ...[
                Text(_tr('review.whatMeans', 'What does this mean?'),
                    textAlign: TextAlign.center, style: DbType.label.copyWith(color: c.textMuted)),
                const SizedBox(height: DbSpace.x2),
                Text(card['word']?.toString() ?? '',
                    textAlign: TextAlign.center,
                    style: DbType.titleLg.copyWith(fontSize: 44, color: c.text)),
                if (_status != null && card['pronunciation'] != null)
                  Text(card['pronunciation'].toString(),
                      textAlign: TextAlign.center, style: DbType.body.copyWith(color: c.textMuted)),
                if ((card['audio_url']?.toString() ?? '').isNotEmpty)
                  Center(
                    child: IconButton(
                      onPressed: () => _play(card['audio_url']?.toString()),
                      icon: Icon(LucideIcons.volume2, color: c.info),
                    ),
                  ),
              ],
              const SizedBox(height: DbSpace.x5),
              Challenge(
                options: [
                  for (var k = 0; k < options.length; k++) ChallengeOption(id: '$k', text: options[k]),
                ],
                selectedId: selId,
                status: _status,
                onSelect: (id) {
                  final k = int.tryParse(id);
                  if (_status == null && k != null && k < options.length) {
                    setState(() => _selected = options[k]);
                  }
                },
                disabled: _status != null,
              ),
              if (_status == false) ...[
                const SizedBox(height: DbSpace.x4),
                Text(
                  '${card['word']} = ${card['translation']}'
                  '${card['pronunciation'] != null ? ' (${card['pronunciation']})' : ''}',
                  textAlign: TextAlign.center,
                  style: DbType.body.copyWith(color: c.danger),
                ),
              ],
              if (_status != null) ...[
                const SizedBox(height: DbSpace.x3),
                Center(
                  child: HearItButton(
                    word: card['word']?.toString() ?? '',
                    lang: _clipLang(card, context.read<LearningProvider>().learningLang),
                  ),
                ),
              ],
              const SizedBox(height: DbSpace.x6),
              DbButton(
                label: _status == null
                    ? _tr('lesson.check', 'Check')
                    : _tr('auto.continue', 'Continue'),
                onPressed: (_status == null && _selected == null) ? null : _check,
                expand: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Language of the "Hear it" clip search for a review card. Review cards can
/// come from any course, so use the card's own course - not the language the
/// learner last picked - or an English word is searched in Chinese clips and
/// shows "No clips yet".
String? _clipLang(Map card, String? fallback) {
  final id = (card['course_id'] ?? '').toString();
  if (id.startsWith('english')) return 'en';
  if (id.startsWith('chinese')) return 'zh';
  if (id.startsWith('spanish')) return 'es';
  if (id.startsWith('turkish')) return 'tr';
  if (id.startsWith('arabic')) return 'ar';
  // Unknown course: read the word's own script.
  final word = (card['word'] ?? '').toString();
  if (RegExp(r'[\u4e00-\u9fff]').hasMatch(word)) return 'zh';
  if (RegExp(r'[\u0600-\u06ff]').hasMatch(word)) return 'ar';
  return fallback;
}
