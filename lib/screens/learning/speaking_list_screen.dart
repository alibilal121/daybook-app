import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/speaking.dart';
import '../../providers/speaking_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/empty_view.dart';
import '../../widgets/common/loading_view.dart';
import '../../widgets/media/duo_image.dart';

class SpeakingListScreen extends StatefulWidget {
  const SpeakingListScreen({super.key});

  @override
  State<SpeakingListScreen> createState() => _SpeakingListScreenState();
}

class _SpeakingListScreenState extends State<SpeakingListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SpeakingProvider>().loadPrompts(force: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Consumer<SpeakingProvider>(
          builder: (context, sp, _) {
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
                              Text('SPEAKING',
                                  style: AppText.dateLine(p.slate)),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(daybookDateLine(),
                              style: AppText.dateLine(p.slate)),
                          const SizedBox(height: 10),
                          Text('Speaking', style: AppText.sectionTitle(p.ink)),
                          const SizedBox(height: 6),
                          Text(
                            'Record yourself. Get scored by our team.',
                            style: AppText.body(p.slate),
                          ),
                          const SizedBox(height: 24),
                          if (sp.loading && sp.prompts.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 60),
                              child: LoadingView(message: 'Loading prompts…'),
                            )
                          else if (sp.prompts.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 40),
                              child: EmptyView(
                                icon: '🎤',
                                title: 'No speaking prompts yet',
                                message:
                                    'New prompts will appear as you progress.',
                              ),
                            )
                          else
                            ...sp.prompts.map((pr) => Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: _PromptCard(
                                    prompt: pr,
                                    onTap: () => Navigator.pushNamed(
                                      context,
                                      '/speaking/prompt',
                                      arguments: {'promptId': pr.id},
                                    ).then((_) => sp.loadPrompts(force: true)),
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

class _PromptCard extends StatelessWidget {
  final SpeakingPrompt prompt;
  final VoidCallback onTap;

  const _PromptCard({required this.prompt, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = prompt.bestScore >= 4
        ? AppColors.green
        : prompt.attempts > 0
            ? AppColors.amber
            : AppColors.violet;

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
            if (prompt.imageUrl != null)
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: DuoImage(
                  src: prompt.imageUrl,
                  width: 56,
                  height: 56,
                  radius: BorderRadius.circular(12),
                ),
              )
            else
              Container(
                width: 56,
                height: 56,
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.record_voice_over_rounded,
                    color: color, size: 28),
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    prompt.targetText,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: AppColors.neutral700,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    prompt.translation,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.neutral500,
                    ),
                  ),
                  if (prompt.pronunciationHint != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      prompt.pronunciationHint!,
                      style: const TextStyle(
                        fontSize: 11,
                        fontStyle: FontStyle.italic,
                        color: AppColors.neutral400,
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      if (prompt.attempts > 0) ...[
                        const Icon(Icons.mic_rounded,
                            size: 12, color: AppColors.violet),
                        const SizedBox(width: 3),
                        Text(
                          '${prompt.attempts} attempt${prompt.attempts == 1 ? "" : "s"}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.violet,
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      if (prompt.bestScore > 0) ...[
                        const Icon(Icons.star_rounded,
                            size: 12, color: AppColors.amber),
                        const SizedBox(width: 3),
                        Text(
                          'Best ${prompt.bestScore}/5',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.amber,
                          ),
                        ),
                      ] else ...[
                        const Icon(Icons.star_rounded,
                            size: 12, color: AppColors.amber),
                        const SizedBox(width: 3),
                        Text(
                          '+${prompt.xpReward} XP',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.amber,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: color, size: 24),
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
