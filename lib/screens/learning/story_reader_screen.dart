import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:provider/provider.dart';
import '../../core/api/extra_api.dart';
import '../../models/story.dart';
import '../../providers/content_provider.dart';
import '../../theme/duolingo_theme.dart';
import '../../widgets/media/duo_image.dart';
import 'package:daybook_app/widgets/db/db.dart';

class StoryReaderScreen extends StatefulWidget {
  const StoryReaderScreen({super.key, required this.storyId});
  final String storyId;

  @override
  State<StoryReaderScreen> createState() => _StoryReaderScreenState();
}

class _StoryReaderScreenState extends State<StoryReaderScreen> {
  final AudioPlayer _player = AudioPlayer();
  int _currentLine = 0;
  bool _playing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ContentProvider>().loadStoryDetail(widget.storyId);
    });
    _player.playerStateStream.listen((state) {
      if (mounted) {
        setState(() => _playing = state.playing);
      }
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
      final fullUrl =
          url.startsWith('http') ? url : 'https://realtime.erydu.com/api$url';
      await _player.setUrl(fullUrl);
      await _player.play();
    } catch (e) {
      debugPrint('playLine error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, color: DuoPalette.neutral700),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Consumer<ContentProvider>(
        builder: (context, cp, _) {
          final story = cp.storyDetail(widget.storyId);
          if (story == null) {
            return const Center(
              child: CircularProgressIndicator(color: DuoPalette.green),
            );
          }

          return Column(
            children: [
              // Progress dots
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  children: List.generate(story.lines.length, (i) {
                    return Expanded(
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        height: 6,
                        decoration: BoxDecoration(
                          color: i <= _currentLine
                              ? DuoPalette.green
                              : DuoPalette.neutral200,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(height: 20),

              // Story image
              if (story.imageUrl != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: DuoImage(
                    src: story.imageUrl,
                    height: 200,
                    fit: BoxFit.cover,
                    radius: BorderRadius.circular(16),
                  ),
                ),

              const SizedBox(height: 20),

              // Title
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  story.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    color: DuoPalette.neutral700,
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Lines
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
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

              // Bottom controls
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  child: Row(
                    children: [
                      Expanded(
                        child: DuoButton(
                          label: _currentLine < story.lines.length - 1
                              ? 'Next'
                              : 'Finish',
                          onPressed: () {
                            if (_currentLine < story.lines.length - 1) {
                              setState(() => _currentLine++);
                              final next = story.lines[_currentLine];
                              _playLine(next.audioUrl);
                            } else {
                              // Last line — mark story complete (fire and forget)
                              try {
                                context
                                    .read<ExtraApi>()
                                    .storyComplete(widget.storyId);
                              } catch (_) {}
                              Navigator.pop(context);
                            }
                          },
                          variant: DuoButtonVariant.secondary,
                          size: DuoButtonSize.lg,
                          fullWidth: true,
                        ),
                      ),
                    ],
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
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isActive ? DuoPalette.skyLight : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isActive ? DuoPalette.skyBorder : DuoPalette.slate200,
            width: 2,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (line.speakerImageUrl != null)
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: DuoImage(
                  src: line.speakerImageUrl,
                  width: 40,
                  height: 40,
                  radius: BorderRadius.circular(20),
                ),
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (line.speaker != null)
                    Text(
                      line.speaker!,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: DuoPalette.skyText,
                      ),
                    ),
                  const SizedBox(height: 4),
                  Text(
                    line.text,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                      color: DuoPalette.neutral700,
                    ),
                  ),
                  if (line.translation != null && isActive) ...[
                    const SizedBox(height: 6),
                    Text(
                      line.translation!,
                      style: const TextStyle(
                        fontSize: 13,
                        fontStyle: FontStyle.italic,
                        color: DuoPalette.neutral500,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (line.audioUrl != null)
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Icon(
                  isActive ? Icons.volume_up_rounded : Icons.volume_up_outlined,
                  color: isActive ? DuoPalette.skyText : DuoPalette.neutral400,
                  size: 20,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
