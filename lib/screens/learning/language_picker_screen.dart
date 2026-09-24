import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../../providers/learn_path_provider.dart';
import '../../providers/learning_provider.dart';
import '../../core/i18n/l10n.dart';

class LanguagePickerScreen extends StatefulWidget {
  const LanguagePickerScreen({super.key, this.fromOnboarding = false});
  final bool fromOnboarding;

  @override
  State<LanguagePickerScreen> createState() => _LanguagePickerScreenState();
}

class _LanguagePickerScreenState extends State<LanguagePickerScreen> {
  bool _loading = true;
  int? _busyIndex;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final lp = context.read<LearningProvider>();
      await lp.loadCourses(force: true);
      if (mounted) setState(() => _loading = false);
    });
  }

  Future<void> _pick(String courseId, int index) async {
    setState(() => _busyIndex = index);
    final lp = context.read<LearnPathProvider>();
    final ok = await lp.enroll(courseId);
    if (!mounted) return;
    setState(() => _busyIndex = null);
    if (ok) {
      Navigator.pushReplacementNamed(context, '/learn');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t('auto.could_not_enroll_try_again'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final lp = context.watch<LearningProvider>();
    final courses = lp.courses;

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: LayoutBuilder(builder: (context, constraints) {
          final wide = constraints.maxWidth >= 700;
          final crossCount = wide ? 3 : 2;

          return Column(
            children: [
              // Header
              Padding(
                padding: EdgeInsets.fromLTRB(
                  wide ? DbSpace.x10 : DbSpace.x5,
                  wide ? DbSpace.x8 : DbSpace.x5,
                  wide ? DbSpace.x10 : DbSpace.x5,
                  DbSpace.x4,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.fromOnboarding)
                      Row(
                        children: [
                          IconButton(
                            onPressed: () => Navigator.pop(context),
                            icon: Icon(LucideIcons.arrowLeft, color: c.textMuted),
                            splashRadius: 22,
                          ),
                        ],
                      ),
                    Text(context.t('auto.choose_a_course'), style: DbType.heading.copyWith(color: c.text, fontSize: 30)),
                    const SizedBox(height: DbSpace.x2),
                    Text(
                      context.t('auto.what_would_you_like_to_learn'),
                      style: DbType.bodyLg.copyWith(color: c.textMuted),
                    ),
                  ],
                ),
              ),

              // Grid
              Expanded(
                child: AnimatedSwitcher(
                  duration: DbMotion.base,
                  switchInCurve: DbMotion.easeOut,
                  switchOutCurve: DbMotion.easeIn,
                  child: _loading
                      ? const Padding(
                          key: ValueKey('loading'),
                          padding: EdgeInsets.all(DbSpace.x5),
                          child: DbStatGridSkeleton(count: 4, height: 140),
                        )
                      : courses.isEmpty
                          ? DbEmptyState(
                              key: const ValueKey('empty'),
                              icon: LucideIcons.graduationCap,
                              title: context.t('auto.no_courses_available'),
                            )
                          : SingleChildScrollView(
                              key: const ValueKey('loaded'),
                              padding: EdgeInsets.symmetric(
                                horizontal: wide ? DbSpace.x10 : DbSpace.x5,
                                vertical: DbSpace.x3,
                              ),
                              child: GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: crossCount,
                                  mainAxisSpacing: DbSpace.x3 + 2,
                                  crossAxisSpacing: DbSpace.x3 + 2,
                                  childAspectRatio: 0.85,
                                ),
                                itemCount: courses.length,
                                itemBuilder: (context, i) {
                                  final course = courses[i];
                                  final busy = _busyIndex == i;
                                  return _CourseTile(
                                    icon: course.icon,
                                    title: course.name,
                                    language: course.language,
                                    busy: busy,
                                    onTap: busy ? null : () => _pick(course.id, i),
                                  );
                                },
                              ),
                            ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

class _CourseTile extends StatelessWidget {
  const _CourseTile({
    required this.icon,
    required this.title,
    required this.language,
    required this.busy,
    this.onTap,
  });
  final String icon;
  final String title;
  final String language;
  final bool busy;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return DbCard(
      onTap: onTap,
      child: busy
          ? Center(
              child: SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation(c.primary),
                ),
              ),
            )
          : Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(icon, style: const TextStyle(fontSize: 56)),
                const SizedBox(height: DbSpace.x3),
                Text(
                  language.toUpperCase(),
                  style: DbType.label.copyWith(color: c.textMuted),
                ),
                const SizedBox(height: DbSpace.x1),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: DbType.titleLg.copyWith(color: c.text, fontSize: 15),
                ),
              ],
            ),
    );
  }
}
