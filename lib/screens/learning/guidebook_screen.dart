import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/practice_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common/loading_view.dart';

class GuidebookScreen extends StatefulWidget {
  final String unitId;
  final String? unitTitle;

  const GuidebookScreen({
    super.key,
    required this.unitId,
    this.unitTitle,
  });

  @override
  State<GuidebookScreen> createState() => _GuidebookScreenState();
}

class _GuidebookScreenState extends State<GuidebookScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PracticeProvider>().loadGuidebook(widget.unitId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Consumer<PracticeProvider>(
          builder: (context, pp, _) {
            final g = pp.guidebookFor(widget.unitId);

            if (g == null) {
              return const LoadingView(message: 'Loading guidebook…');
            }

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
                              Text('GUIDEBOOK',
                                  style: AppText.dateLine(p.slate)),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(daybookDateLine(),
                              style: AppText.dateLine(p.slate)),
                          const SizedBox(height: 10),
                          Text(
                            widget.unitTitle ?? g.title,
                            style: AppText.sectionTitle(p.ink),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Grammar, phrases and tips for this unit.',
                            style: AppText.body(p.slate),
                          ),
                          const SizedBox(height: 32),
                          if (g.grammarNotes.isNotEmpty) ...[
                            _Section(
                              icon: '📐',
                              title: 'Grammar',
                              color: AppColors.sky,
                              body: g.grammarNotes,
                            ),
                            const SizedBox(height: 20),
                          ],
                          if (g.keyPhrases.isNotEmpty) ...[
                            _Section(
                              icon: '💬',
                              title: 'Key Phrases',
                              color: AppColors.green,
                              body: g.keyPhrases,
                            ),
                            const SizedBox(height: 20),
                          ],
                          if (g.tips.isNotEmpty) ...[
                            _Section(
                              icon: '💡',
                              title: 'Tips',
                              color: AppColors.amber,
                              body: g.tips,
                            ),
                          ],
                          if (g.grammarNotes.isEmpty &&
                              g.keyPhrases.isEmpty &&
                              g.tips.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 60),
                              child: Center(
                                child: Column(
                                  children: [
                                    const Text('📘',
                                        style: TextStyle(fontSize: 60)),
                                    const SizedBox(height: 16),
                                    Text(
                                      'No guidebook yet',
                                      style: AppText.body(p.slate),
                                    ),
                                  ],
                                ),
                              ),
                            ),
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

class _Section extends StatelessWidget {
  final String icon;
  final String title;
  final Color color;
  final String body;

  const _Section({
    required this.icon,
    required this.title,
    required this.color,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3), width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(icon, style: const TextStyle(fontSize: 22)),
              const SizedBox(width: 10),
              Text(
                title,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            body,
            style: const TextStyle(
              fontSize: 15,
              height: 1.55,
              color: AppColors.neutral700,
            ),
          ),
        ],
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
