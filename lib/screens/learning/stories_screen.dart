import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/story.dart';
import '../../providers/content_provider.dart';
import '../../providers/learn_path_provider.dart';
import '../../theme/duolingo_theme.dart';
import '../../widgets/media/duo_image.dart';
import 'package:daybook_app/widgets/db/db.dart';

class StoriesScreen extends StatefulWidget {
  const StoriesScreen({super.key, this.courseId});
  final String? courseId;

  @override
  State<StoriesScreen> createState() => _StoriesScreenState();
}

class _StoriesScreenState extends State<StoriesScreen> {
  String? _cid;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final lp = context.read<LearnPathProvider>();
      _cid = widget.courseId ?? lp.path.active?.id;
      if (_cid != null) {
        context.read<ContentProvider>().loadStories(_cid!);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded,
              color: DuoPalette.neutral700),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Stories',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: DuoPalette.neutral700,
            letterSpacing: -0.5,
          ),
        ),
      ),
      body: Consumer<ContentProvider>(
        builder: (context, cp, _) {
          if (_cid == null) {
            return const Center(child: Text('No active course'));
          }

          if (cp.loadingStories && cp.storiesFor(_cid!).isEmpty) {
            return const Center(
              child: CircularProgressIndicator(color: DuoPalette.green),
            );
          }

          final stories = cp.storiesFor(_cid!);
          if (stories.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('📖', style: TextStyle(fontSize: 64)),
                    SizedBox(height: 16),
                    Text(
                      'No stories yet',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: DuoPalette.neutral700,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Stories will appear here soon',
                      style: TextStyle(color: DuoPalette.neutral500),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: stories.length,
            itemBuilder: (context, i) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _StoryCard(
                  story: stories[i],
                  onTap: () => Navigator.pushNamed(
                    context,
                    '/story',
                    arguments: {'storyId': stories[i].id},
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _StoryCard extends StatelessWidget {
  const _StoryCard({required this.story, required this.onTap});
  final Story story;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border(
            top: BorderSide(color: DuoPalette.slate200, width: 2),
            left: BorderSide(color: DuoPalette.slate200, width: 2),
            right: BorderSide(color: DuoPalette.slate200, width: 2),
            bottom: BorderSide(color: DuoPalette.slate200, width: 4),
          ),
        ),
        child: Row(
          children: [
            DuoImage(
              src: story.imageUrl,
              width: 72,
              height: 72,
              radius: BorderRadius.circular(12),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    story.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      color: DuoPalette.neutral700,
                    ),
                  ),
                  if (story.description.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      story.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: DuoPalette.neutral500,
                        height: 1.35,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: DuoPalette.orange.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '+${story.xpReward} XP',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: DuoPalette.orange,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Lvl ${story.difficulty}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: DuoPalette.neutral400,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                color: DuoPalette.neutral400, size: 28),
          ],
        ),
      ),
    );
  }
}
