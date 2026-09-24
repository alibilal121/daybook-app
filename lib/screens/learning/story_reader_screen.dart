import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../../core/api/extra_api.dart';
import '../../models/story.dart';
import '../../providers/content_provider.dart';
import '../../widgets/media/duo_image.dart';
import '../../core/i18n/l10n.dart';

class StoryReaderScreen extends StatefulWidget {
  const StoryReaderScreen({super.key, required this.storyId});
  final String storyId;

  @override
  State<StoryReaderScreen> createState() => _StoryReaderScreenState();
}

class _StoryReaderScreenState extends State<StoryReaderScreen> {
  final AudioPlayer _player = AudioPlayer();
  int _currentLine = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ContentProvider>().loadStoryDetail(widget.storyId);
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _playLine(String? url) async {
    if (url == null || url.isEmpty) return;
    try {
      final fullUrl = url.startsWith('http')
          ? url
          : 'https://realtime.erydu.com/api$url';
      await _player.setUrl(fullUrl);
      await _player.play();
    } catch (e) {
      debugPrint('playLine error: $e');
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
                  child: DuoImage(
                    src: story.imageUrl,
                    height: 200,
                    fit: BoxFit.cover,
                    radius: DbRadius.rXl,
                  ),
                ),

              const SizedBox(height: DbSpace.x5),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: DbSpace.x6),
                child: Text(
                  story.title,
                  textAlign: TextAlign.center,
                  style: DbType.heading.copyWith(color: c.text),
                ),
              ),

              const SizedBox(height: DbSpace.x6),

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
                        setState(() => _currentLine = i);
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
                    DbSpace.x5, DbSpace.x3, DbSpace.x5, DbSpace.x5,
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
                        setState(() => _currentLine++);
                        _playLine(next.audioUrl);
                      } else {
                        try {
                          context
                              .read<ExtraApi>()
                              .storyComplete(widget.storyId);
                        } catch (_) {}
                        Navigator.pop(context);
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
                padding: const EdgeInsets.only(right: DbSpace.x3),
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
                padding: const EdgeInsets.only(left: DbSpace.x2),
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
