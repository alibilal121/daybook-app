import 'package:daybook_app/core/config/app_config.dart';
import 'package:flutter/material.dart';
import '../../widgets/learning/weekly_goal_card.dart';
import 'package:just_audio/just_audio.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../models/vocabulary.dart';
import '../../providers/content_provider.dart';
import '../../providers/learn_path_provider.dart';
import '../../widgets/media/duo_image.dart';
import 'package:daybook_app/widgets/db/db.dart';
import '../../features/hear_it/hear_it_button.dart';
import '../../providers/learning_provider.dart';
import '../../core/i18n/l10n.dart';

class VocabularyScreen extends StatefulWidget {
  const VocabularyScreen({super.key, this.courseId});
  final String? courseId;

  @override
  State<VocabularyScreen> createState() => _VocabularyScreenState();
}

class _VocabularyScreenState extends State<VocabularyScreen> {
  final AudioPlayer _player = AudioPlayer();
  String? _cid;
  String _query = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final lp = context.read<LearnPathProvider>();
      _cid = widget.courseId ?? lp.path.active?.id;
      if (_cid != null) {
        context.read<ContentProvider>().loadVocab(_cid!);
      }
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _play(String? url) async {
    if (url == null || url.isEmpty) return;
    try {
      final fullUrl =
          url.startsWith('http') ? url : '${AppConfig.apiOrigin}/api$url';
      await _player.setUrl(fullUrl);
      await _player.play();
    } catch (e) {
      debugPrint('play error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.t('learn.vocabulary'))),
      body: Consumer<ContentProvider>(
        builder: (context, cp, _) {
          Widget child;
          if (_cid == null) {
            child = DbEmptyState(
              key: const ValueKey('no-course'),
              icon: LucideIcons.bookOpen,
              title: context.t('auto.no_active_course'),
            );
          } else if (cp.loadingVocab && cp.vocabFor(_cid!).isEmpty) {
            child = const Padding(
              key: ValueKey('loading'),
              padding: EdgeInsets.all(DbSpace.x4),
              child: DbListSkeleton(rows: 6, showAvatar: false),
            );
          } else {
            final all = cp.vocabFor(_cid!);
            final items = _query.isEmpty
                ? all
                : all
                    .where((v) =>
                        v.word.toLowerCase().contains(_query.toLowerCase()) ||
                        v.translation
                            .toLowerCase()
                            .contains(_query.toLowerCase()))
                    .toList();

            child = Column(
              key: const ValueKey('loaded'),
              children: [
                const WeeklyGoalCard(),
                // Search
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    DbSpace.x4,
                    DbSpace.x2,
                    DbSpace.x4,
                    DbSpace.x2,
                  ),
                  child: TextField(
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      hintText: context.t('auto.search_words'),
                      prefixIcon: Icon(LucideIcons.search, size: 20),
                    ),
                  ),
                ),

                // List
                Expanded(
                  child: items.isEmpty
                      ? (cp.vocabFailed(_cid!)
                          ? DbEmptyState(
                              icon: LucideIcons.wifiOff,
                              title: context.t('auto.couldnt_load_vocabulary'),
                              body: context.t(
                                  'auto.check_your_connection_and_try_again'),
                              actionLabel: context.t('common.retry'),
                              onAction: () => context
                                  .read<ContentProvider>()
                                  .loadVocab(_cid!, force: true),
                            )
                          : DbEmptyState(
                              icon: LucideIcons.languages,
                              title: context.t('auto.no_vocabulary_yet'),
                            ))
                      : ListView.separated(
                          padding: const EdgeInsets.all(DbSpace.x4),
                          itemCount: items.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: DbSpace.x2 + 2),
                          itemBuilder: (context, i) {
                            return _VocabTile(
                              item: items[i],
                              onPlay: () => _play(items[i].audioUrl),
                            );
                          },
                        ),
                ),
              ],
            );
          }

          return AnimatedSwitcher(
            duration: DbMotion.base,
            switchInCurve: DbMotion.easeOut,
            switchOutCurve: DbMotion.easeIn,
            child: child,
          );
        },
      ),
    );
  }
}

class _VocabTile extends StatelessWidget {
  const _VocabTile({required this.item, required this.onPlay});
  final VocabularyItem item;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return DbCard(
      padding: const EdgeInsets.all(DbSpace.x3 + 2),
      child: Row(
        children: [
          if (item.imageUrl != null)
            Padding(
              padding: const EdgeInsets.only(right: DbSpace.x3),
              child: DuoImage(
                src: item.imageUrl,
                width: 56,
                height: 56,
                radius: DbRadius.rMd,
              ),
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.word,
                    style:
                        DbType.titleLg.copyWith(color: c.text, fontSize: 17)),
                if (item.pronunciation != null)
                  Text(
                    item.pronunciation!,
                    style: DbType.caption.copyWith(
                      fontStyle: FontStyle.italic,
                      color: c.textMuted,
                    ),
                  ),
                const SizedBox(height: 4),
                Text(item.translation,
                    style: DbType.body.copyWith(color: c.text)),
                if (item.exampleSentence != null) ...[
                  const SizedBox(height: DbSpace.x1 + 2),
                  Text(
                    '"${item.exampleSentence}"',
                    style: DbType.caption.copyWith(
                      fontStyle: FontStyle.italic,
                      color: c.textFaint,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (item.audioUrl != null)
            IconButton(
              onPressed: onPlay,
              icon: Icon(LucideIcons.volume2, color: c.primary),
            ),
          HearItButton(
            word: item.word,
            lang: context.read<LearningProvider>().learningLang,
            iconOnly: true,
          ),
        ],
      ),
    );
  }
}
