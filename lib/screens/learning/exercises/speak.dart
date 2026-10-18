import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../../core/i18n/l10n.dart';
import '../../../models/exercise.dart';
import '../../../widgets/db/db.dart';

const _digits = {
  '0': '零', '1': '一', '2': '二', '3': '三', '4': '四', '5': '五',
  '6': '六', '7': '七', '8': '八', '9': '九', '10': '十',
};

/// Strip spaces/punctuation (ASCII + CJK) and spell out digits the
/// recogniser may return, so "10" matches 十. Mirrors React SpeakExercise.
String normalizeSpeech(String text) {
  return text
      .replaceAllMapped(RegExp(r'\d+'), (m) => _digits[m[0]] ?? m[0]!)
      .replaceAll(RegExp(r'''[\s.,!?;:'"。，！？；：、“”‘’()（）]'''), '')
      .toLowerCase();
}

bool speechMatches(String heard, String target) {
  final h = normalizeSpeech(heard);
  final t = normalizeSpeech(target);
  return t.isNotEmpty && (h == t || h.contains(t));
}

/// Graded pronunciation drill (`type: 'speak'`). The device's speech
/// recogniser transcribes the learner; a match → onComplete(true), two
/// misses → onComplete(false). No recogniser / no mic → [onSkip], which
/// moves on with no penalty. Matches React components/lesson/SpeakExercise.jsx.
class SpeakExercise extends StatefulWidget {
  const SpeakExercise({
    super.key,
    required this.exercise,
    required this.onComplete,
    required this.onSkip,
    this.disabled = false,
  });

  final Exercise exercise;
  final ValueChanged<bool> onComplete;
  final VoidCallback onSkip;
  final bool disabled;

  @override
  State<SpeakExercise> createState() => _SpeakExerciseState();
}

class _SpeakExerciseState extends State<SpeakExercise> {
  final SpeechToText _speech = SpeechToText();
  bool _ready = false;
  bool _checked = false;
  bool _listening = false;
  bool _reported = false;
  String _heard = '';
  int _misses = 0;
  String? _error; // 'unsupported' | 'mic' | 'failed'

  String get _target => widget.exercise.correctAnswer;
  String get _localeId =>
      (widget.exercise.metadata['lang']?.toString() ?? 'zh-CN').replaceAll('-', '_');

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      final ok = await _speech.initialize(
        onError: _onError,
        onStatus: (s) {
          if (!mounted) return;
          if (s == 'done' || s == 'notListening') setState(() => _listening = false);
        },
      );
      if (!mounted) return;
      setState(() {
        _ready = ok;
        _checked = true;
        if (!ok) _error = 'unsupported';
      });
    } catch (_) {
      if (mounted) setState(() { _checked = true; _error = 'unsupported'; });
    }
  }

  void _onError(SpeechRecognitionError e) {
    if (!mounted) return;
    final msg = e.errorMsg;
    setState(() {
      _listening = false;
      if (msg.contains('permission')) {
        _error = 'mic';
      } else if (e.permanent && msg != 'error_no_match' && msg != 'error_speech_timeout') {
        _error = 'failed';
      }
    });
  }

  Future<void> _start() async {
    if (!_ready || widget.disabled || _reported) return;
    setState(() { _heard = ''; _listening = true; });
    await _speech.listen(
      onResult: _onResult,
      listenOptions: SpeechListenOptions(
        localeId: _localeId,
        partialResults: false,
        listenFor: const Duration(seconds: 8),
        pauseFor: const Duration(seconds: 2),
      ),
    );
  }

  void _onResult(SpeechRecognitionResult r) {
    if (!r.finalResult || _reported) return;
    final alts = [r.recognizedWords, ...r.alternates.map((a) => a.recognizedWords)];
    setState(() => _heard = r.recognizedWords);
    if (alts.any((a) => speechMatches(a, _target))) {
      _reported = true;
      widget.onComplete(true);
    } else {
      setState(() => _misses++);
      if (_misses >= 2) {
        _reported = true;
        widget.onComplete(false);
      }
    }
  }

  @override
  void dispose() {
    _speech.cancel();
    super.dispose();
  }

  Widget _skipButton(BuildContext context) => TextButton(
        onPressed: widget.onSkip,
        child: Text(context.t('lesson.speakSkip') == 'lesson.speakSkip'
            ? context.t('lesson.speakSkip')
            : context.t('lesson.speakSkip')),
      );

  String _tr(BuildContext context, String key, String fallback) {
    final v = context.t(key);
    return v == key ? fallback : v;
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final pinyin = widget.exercise.metadata['pinyin']?.toString();

    if (!_checked) {
      return const Padding(
        padding: EdgeInsets.all(DbSpace.x6),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null) {
      final msg = switch (_error) {
        'mic' => _tr(context, 'lesson.speakNoMic', 'Microphone access is blocked.'),
        'failed' => _tr(context, 'lesson.speakFailed', "Couldn't hear you just now."),
        _ => _tr(context, 'lesson.speakUnsupported', "Speaking exercises aren't supported on this device."),
      };
      return Container(
        padding: const EdgeInsets.all(DbSpace.x5),
        decoration: BoxDecoration(
          color: c.surfaceAlt,
          borderRadius: DbRadius.rXl,
          border: Border.all(color: c.border, width: 2),
        ),
        child: Column(children: [
          Text(msg, textAlign: TextAlign.center, style: DbType.body.copyWith(color: c.textMuted)),
          const SizedBox(height: DbSpace.x3),
          _skipButton(context),
        ]),
      );
    }

    return Column(
      children: [
        Text(_target, style: DbType.titleLg.copyWith(fontSize: 36, color: c.text)),
        if (pinyin != null) ...[
          const SizedBox(height: DbSpace.x1),
          Text(pinyin, style: DbType.body.copyWith(color: c.textMuted)),
        ],
        const SizedBox(height: DbSpace.x5),
        GestureDetector(
          onTap: widget.disabled ? null : (_listening ? () => _speech.stop() : _start),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: (_listening ? c.danger : c.info).withValues(alpha: 0.1),
              border: Border.all(color: _listening ? c.danger : c.info, width: 4),
            ),
            child: Icon(
              _listening ? LucideIcons.square : LucideIcons.mic,
              size: 40,
              color: _listening ? c.danger : c.info,
            ),
          ),
        ),
        const SizedBox(height: DbSpace.x2),
        Text(
          _listening
              ? _tr(context, 'lesson.speakListening', 'Listening…')
              : _tr(context, 'lesson.speakStart', 'Tap and speak'),
          style: DbType.label.copyWith(color: c.textMuted),
        ),
        if (_heard.isNotEmpty && _misses > 0) ...[
          const SizedBox(height: DbSpace.x3),
          Text(
            '${_tr(context, 'lesson.speakHeard', 'We heard:')} $_heard'
            '${_misses < 2 ? ' — ${_tr(context, 'lesson.speakTryAgain', 'try again')}' : ''}',
            textAlign: TextAlign.center,
            style: DbType.body.copyWith(color: c.danger),
          ),
        ],
        const SizedBox(height: DbSpace.x2),
        _skipButton(context),
      ],
    );
  }
}
