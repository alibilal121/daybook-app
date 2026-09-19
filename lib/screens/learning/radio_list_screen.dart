import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/radio.dart';
import '../../providers/radio_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/empty_view.dart';
import '../../widgets/common/loading_view.dart';
import '../../widgets/media/duo_image.dart';

class RadioListScreen extends StatefulWidget {
  const RadioListScreen({super.key});

  @override
  State<RadioListScreen> createState() => _RadioListScreenState();
}

class _RadioListScreenState extends State<RadioListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<RadioProvider>().loadEpisodes(force: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Consumer<RadioProvider>(
          builder: (context, rp, _) {
            return LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 900;
                return SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: wide ? 40 : 24,
                    vertical: wide ? 32 : 24,
                  ),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 800),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              _backButton(() => Navigator.pop(context)),
                              const SizedBox(width: 8),
                              Text('DUORADIO',
                                  style: AppText.dateLine(p.slate)),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(daybookDateLine(),
                              style: AppText.dateLine(p.slate)),
                          const SizedBox(height: 10),
                          Text('Radio', style: AppText.sectionTitle(p.ink)),
                          const SizedBox(height: 6),
                          Text(
                            'Short audio stories to train your ear.',
                            style: AppText.body(p.slate),
                          ),
                          const SizedBox(height: 24),
                          if (rp.loading && rp.episodes.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 60),
                              child: LoadingView(message: 'Loading episodes…'),
                            )
                          else if (rp.episodes.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 40),
                              child: EmptyView(
                                icon: '📻',
                                title: 'No episodes yet',
                                message: 'New radio episodes will appear soon.',
                              ),
                            )
                          else
                            ...rp.episodes.map((e) => Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: _EpisodeCard(
                                    episode: e,
                                    onTap: () => Navigator.pushNamed(
                                      context,
                                      '/radio/episode',
                                      arguments: {'episodeId': e.id},
                                    ).then((_) => rp.loadEpisodes(force: true)),
                                  ),
                                )),
                          const SizedBox(height: 32),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _EpisodeCard extends StatelessWidget {
  final RadioEpisode episode;
  final VoidCallback onTap;

  const _EpisodeCard({required this.episode, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = episode.completed ? AppColors.green : AppColors.violet;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border(
            top: BorderSide(color: color, width: 2),
            left: BorderSide(color: color, width: 2),
            right: BorderSide(color: color, width: 2),
            bottom: BorderSide(color: color, width: 4),
          ),
        ),
        child: Row(
          children: [
            Stack(
              children: [
                DuoImage(
                  src: episode.coverImageUrl,
                  width: 72,
                  height: 72,
                  radius: BorderRadius.circular(12),
                ),
                Positioned(
                  right: 4,
                  bottom: 4,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      episode.completed
                          ? Icons.check_rounded
                          : Icons.play_arrow_rounded,
                      size: 14,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('📻', style: TextStyle(fontSize: 12)),
                      const SizedBox(width: 4),
                      Text(
                        'DUORADIO',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    episode.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      color: AppColors.neutral700,
                    ),
                  ),
                  if (episode.description.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      episode.description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.neutral500,
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(Icons.schedule_rounded,
                          size: 12, color: AppColors.neutral400),
                      const SizedBox(width: 3),
                      Text(
                        episode.durationLabel,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.neutral500,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Icon(Icons.star_rounded,
                          size: 12, color: AppColors.amber),
                      const SizedBox(width: 3),
                      Text(
                        '+${episode.xpReward} XP',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.amber,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: color, size: 26),
          ],
        ),
      ),
    );
  }
}

Widget _backButton(VoidCallback onTap) {
  return Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.neutral200, width: 2),
        ),
        child: const Icon(Icons.arrow_back_rounded,
            color: AppColors.neutral700, size: 22),
      ),
    ),
  );
}
