import 'package:daybook_app/core/config/app_config.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../../models/story.dart';
import '../../providers/content_provider.dart';
import '../../widgets/media/duo_image.dart';
import '../../widgets/learning/story_cover_tile.dart';
import '../../core/i18n/l10n.dart';

class StoryReaderScreen extends StatefulWidget {
  const StoryReaderScreen({super.key, required this.storyId});
  final String storyId;

  @override
  State<StoryReaderScreen> createState() => _StoryReaderScreenState();
}

class _StoryReaderScreenState extends State<StoryReaderScreen> {
  final AudioPlayer _player = AudioPlayer();
  int _audioGeneration = 0;
  bool _autoPlaying = false;
  bool _audioFailed = false;
  StreamSubscription<PlayerState>? _storyAudioSubscription;
  int _currentLine = 0;
  bool _checking = false; // after the last line: the reading check
  bool _saving = false;
  bool _done = false;
  String? _error;
  final Map<int, int> _answers = {};

  bool get _ar => Localizations.localeOf(context).languageCode == 'ar';

  String _tr(String key, String en, String ar) {
    final v = context.t(key);
    return v == key ? (_ar ? ar : en) : v;
  }

  Future<void> _complete(StoryDetail story) async {
    setState(() {
      _saving = true;
      _error = null;
    });
    final code = await context.read<ContentProvider>().completeStory(story.id,
        [for (var i = 0; i < story.questions.length; i++) _answers[i] ?? -1]);
    if (!mounted) return;
    setState(() {
      _saving = false;
      if (code == null) {
        _done = true;
      } else {
        _error = code == 'STORY_CHECK_AGAIN'
            ? _tr(
                'stories.checkAgain',
                'One or more answers need another look. Read the story again and try once more.',
                'إجابة أو أكثر تحتاج إلى مراجعة. اقرأ القصة مجددًا وحاول مرة أخرى.')
            : _tr(
                'stories.saveError',
                'Your progress could not be saved. Please try again.',
                'تعذر حفظ تقدمك. حاول مرة أخرى.');
      }
    });
  }

  Widget _checkView(StoryDetail story, DbColors c) {
    final ready = story.questions.isEmpty ||
        List.generate(story.questions.length, (i) => _answers.containsKey(i))
            .every((v) => v);
    if (_done || story.completed) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(DbSpace.x6),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(LucideIcons.checkCircle, size: 48, color: c.primary),
            const SizedBox(height: DbSpace.x3),
            Text(_tr('stories.completed', 'Story completed', 'اكتملت القصة'),
                style: DbType.heading.copyWith(color: c.text)),
            const SizedBox(height: DbSpace.x2),
            Text(
                _tr('stories.saved', 'Your reading progress is saved.',
                    'تم حفظ تقدمك في القراءة.'),
                style: DbType.caption.copyWith(color: c.textMuted)),
            const SizedBox(height: DbSpace.x5),
            DbButton(
              label: _tr(
                  'stories.backUnit', 'Back to the unit', 'العودة إلى الوحدة'),
              variant: DbButtonVariant.primary,
              size: DbButtonSize.lg,
              onPressed: () => Navigator.pop(context),
            ),
          ]),
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(DbSpace.x5),
      children: [
        Text(
          story.questions.isEmpty
              ? _tr('stories.finishReading', 'Finished reading?',
                  'هل أنهيت القراءة؟')
              : _tr('stories.check', 'A quick reading check',
                  'اختبار قراءة سريع'),
          style: DbType.heading.copyWith(color: c.text),
        ),
        const SizedBox(height: DbSpace.x4),
        for (var i = 0; i < story.questions.length; i++) ...[
          Text(story.questions[i].textFor(_ar),
              style: DbType.bodyLg
                  .copyWith(fontWeight: FontWeight.w700, color: c.text)),
          const SizedBox(height: DbSpace.x2),
          for (var j = 0; j < story.questions[i].optionsFor(_ar).length; j++)
            Padding(
              padding: const EdgeInsets.only(bottom: DbSpace.x2),
              child: InkWell(
                borderRadius: DbRadius.rXl,
                onTap: () => setState(() => _answers[i] = j),
                child: Container(
                  padding: const EdgeInsets.all(DbSpace.x3),
                  decoration: BoxDecoration(
                    color: _answers[i] == j ? c.primarySubtle : c.surface,
                    borderRadius: DbRadius.rXl,
                    border: Border.all(
                        color: _answers[i] == j ? c.primary : c.border,
                        width: _answers[i] == j ? 1.6 : 1),
                  ),
                  child: Row(children: [
                    Expanded(
                        child: Text(story.questions[i].optionsFor(_ar)[j],
                            style: DbType.body.copyWith(color: c.text))),
                    if (_answers[i] == j)
                      Icon(LucideIcons.check, size: 18, color: c.primary),
                  ]),
                ),
              ),
            ),
          const SizedBox(height: DbSpace.x4),
        ],
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: DbSpace.x3),
            child:
                Text(_error!, style: DbType.caption.copyWith(color: c.danger)),
          ),
        DbButton(
          label: _saving
              ? _tr('stories.saving', 'Saving…', 'جارٍ الحفظ…')
              : _tr('stories.complete', 'Complete the story', 'أنهِ القصة'),
          variant: DbButtonVariant.primary,
          size: DbButtonSize.lg,
          expand: true,
          onPressed: (!ready || _saving) ? null : () => _complete(story),
        ),
        TextButton(
          onPressed: () => setState(() {
            _checking = false;
            _error = null;
          }),
          child: Text(_tr('stories.reread', 'Read again', 'اقرأ مجددًا')),
        ),
      ],
    );
  }

  @override
  void initState() {
    super.initState();
    _storyAudioSubscription = _player.playerStateStream.listen((state) {
      if (!mounted ||
          !_autoPlaying ||
          !state.playing ||
          state.processingState != ProcessingState.completed) {
        return;
      }
      final story = context.read<ContentProvider>().storyDetail(widget.storyId);
      if (story == null || _currentLine + 1 >= story.lines.length) {
        setState(() => _autoPlaying = false);
        return;
      }
      setState(() => _currentLine++);
      _playLine(story.lines[_currentLine].audioUrl);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ContentProvider>().loadStoryDetail(widget.storyId);
    });
  }

  @override
  void dispose() {
    _audioGeneration++;
    _storyAudioSubscription?.cancel();
    _player.dispose();
    super.dispose();
  }

  Future<void> _playLine(String? url) async {
    final generation = ++_audioGeneration;
    if (mounted) setState(() => _audioFailed = false);
    if (url == null || url.isEmpty) {
      if (mounted) {
        setState(() {
          _autoPlaying = false;
          _audioFailed = true;
        });
      }
      await _player.stop();
      return;
    }
    try {
      final fullUrl = url.startsWith('file://') || url.startsWith('http')
          ? url
          : '${AppConfig.apiOrigin}/api$url';
      // Do not wait for playback to finish: moving between story lines should
      // immediately replace the previous clip, without blocking navigation.
      await _player.stop();
      if (!mounted || generation != _audioGeneration) return;
      if (fullUrl.startsWith('file://')) {
        await _player.setFilePath(Uri.parse(fullUrl).toFilePath());
      } else {
        await _player.setUrl(fullUrl);
      }
      if (!mounted || generation != _audioGeneration) return;
      // An interrupted play future is expected when a reader changes lines.
      _player.play().catchError((Object error) {
        if (generation == _audioGeneration && mounted) {
          setState(() {
            _audioFailed = true;
            _autoPlaying = false;
          });
          debugPrint('Story recording playback error: $error');
        }
      });
    } catch (e) {
      if (generation == _audioGeneration &&
          mounted &&
          !e.toString().toLowerCase().contains('interrupted')) {
        setState(() {
          _audioFailed = true;
          _autoPlaying = false;
        });
        debugPrint('Story recording playback error: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(LucideIcons.x),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Consumer<ContentProvider>(
        builder: (context, cp, _) {
          final story = cp.storyDetail(widget.storyId);
          if (story == null && cp.storyLocked(widget.storyId)) {
            return DbEmptyState(
              icon: LucideIcons.lock,
              title: _tr('stories.unlock', 'Finish earlier units',
                  'أكمل الوحدات السابقة'),
              body: _tr(
                  'stories.unlockBody',
                  'This story opens when the units before it are complete.',
                  'تُفتح هذه القصة عند إكمال الوحدات التي قبلها.'),
            );
          }
          if (story == null) {
            if (cp.storyDetailFailed(widget.storyId)) {
              return DbEmptyState(
                icon: LucideIcons.wifiOff,
                title: "Couldn't load story",
                body: 'Check your connection and try again.',
                actionLabel: context.t('common.retry'),
                onAction: () => context
                    .read<ContentProvider>()
                    .loadStoryDetail(widget.storyId, force: true),
              );
            }
            return const Padding(
              padding: EdgeInsets.all(DbSpace.x4),
              child: DbListSkeleton(rows: 4, showAvatar: true),
            );
          }

          if (_checking || _done) return _checkView(story, c);

          return Column(
            children: [
              // Progress dots
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: DbSpace.x6),
                child: Row(
                  children: List.generate(story.lines.length, (i) {
                    return Expanded(
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        height: 6,
                        decoration: BoxDecoration(
                          color: i <= _currentLine ? c.primary : c.border,
                          borderRadius: DbRadius.rPill,
                        ),
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(height: DbSpace.x5),

              if (story.imageUrl != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: DbSpace.x6),
                  child: LayoutBuilder(
                    builder: (context, constraints) => StoryCoverTile(
                      src: story.imageUrl,
                      imageIndex: story.imageIndex,
                      width: constraints.maxWidth,
                      height: 200,
                      radius: DbRadius.rXl,
                    ),
                  ),
                ),

              const SizedBox(height: DbSpace.x5),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: DbSpace.x6),
                child: Text(
                  story.titleFor(_ar),
                  textAlign: TextAlign.center,
                  style: DbType.heading.copyWith(color: c.text),
                ),
              ),

              TextButton.icon(
                onPressed: story.lines.isEmpty
                    ? null
                    : () {
                        if (_autoPlaying) {
                          setState(() => _autoPlaying = false);
                          _audioGeneration++;
                          _player.stop();
                        } else {
                          setState(() {
                            _autoPlaying = true;
                            _currentLine = 0;
                          });
                          _playLine(story.lines.first.audioUrl);
                        }
                      },
                icon: Icon(
                    _autoPlaying ? LucideIcons.square : LucideIcons.volume2),
                label: Text(_autoPlaying
                    ? _tr('stories.stopAudio', 'Stop story', 'إيقاف القصة')
                    : _tr('stories.playAll', 'Listen to the full story',
                        'استمع إلى القصة كاملة')),
              ),
              if (_audioFailed)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: DbSpace.x5),
                  child: Text(
                      _tr(
                          'stories.audioError',
                          'The recording could not play. You can continue reading.',
                          'تعذر تشغيل التسجيل. يمكنك متابعة القراءة.'),
                      style: DbType.caption.copyWith(color: c.textMuted)),
                ),
              const SizedBox(height: DbSpace.x3),

              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: DbSpace.x5),
                  itemCount: story.lines.length,
                  itemBuilder: (context, i) {
                    final line = story.lines[i];
                    return _StoryLineBubble(
                      line: line,
                      isActive: i == _currentLine,
                      onTap: () {
                        setState(() {
                          _autoPlaying = false;
                          _currentLine = i;
                        });
                        _playLine(line.audioUrl);
                      },
                    );
                  },
                ),
              ),

              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    DbSpace.x5,
                    DbSpace.x3,
                    DbSpace.x5,
                    DbSpace.x5,
                  ),
                  child: DbButton(
                    label: _currentLine < story.lines.length - 1
                        ? context.t('learn.next')
                        : context.t('learn.finish'),
                    variant: DbButtonVariant.primary,
                    size: DbButtonSize.lg,
                    expand: true,
                    onPressed: () {
                      if (_currentLine < story.lines.length - 1) {
                        final next = story.lines[_currentLine + 1];
                        setState(() {
                          _autoPlaying = false;
                          _currentLine++;
                        });
                        _playLine(next.audioUrl);
                      } else if (story.completed) {
                        Navigator.pop(context);
                      } else {
                        _autoPlaying = false;
                        _audioGeneration++;
                        _player.stop();
                        setState(() => _checking =
                            true); // reading check, then it is saved
                      }
                    },
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StoryLineBubble extends StatelessWidget {
  const _StoryLineBubble({
    required this.line,
    required this.isActive,
    required this.onTap,
  });
  final StoryLine line;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: DbMotion.fast,
        margin: const EdgeInsets.only(bottom: DbSpace.x3),
        padding: const EdgeInsets.all(DbSpace.x3 + 2),
        decoration: BoxDecoration(
          color: isActive ? c.primarySubtle : c.surface,
          borderRadius: DbRadius.rXl,
          border: Border.all(
            color: isActive ? c.primary : c.border,
            width: isActive ? 1.6 : 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (line.speakerImageUrl != null)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: DbSpace.x3),
                child: DuoImage(
                  src: line.speakerImageUrl,
                  width: 40,
                  height: 40,
                  radius: DbRadius.rPill,
                ),
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (line.speaker != null)
                    Text(line.speaker!,
                        style: DbType.label.copyWith(color: c.primary)),
                  const SizedBox(height: 4),
                  Text(
                    line.text,
                    textDirection:
                        RegExp(r'[\u0600-\u06FF]').hasMatch(line.text)
                            ? TextDirection.rtl
                            : TextDirection.ltr,
                    style: DbType.bodyLg.copyWith(
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                      color: c.text,
                    ),
                  ),
                  if (line.translation != null && isActive) ...[
                    const SizedBox(height: DbSpace.x1 + 2),
                    Text(
                      line.translation!,
                      textDirection:
                          RegExp(r'[\u0600-\u06FF]').hasMatch(line.translation!)
                              ? TextDirection.rtl
                              : TextDirection.ltr,
                      style: DbType.caption.copyWith(
                        fontStyle: FontStyle.italic,
                        color: c.textMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (line.audioUrl != null)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: DbSpace.x2),
                child: Icon(
                  LucideIcons.volume2,
                  color: isActive ? c.primary : c.textFaint,
                  size: 20,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
