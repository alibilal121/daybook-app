import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../../providers/learn_path_provider.dart';
import '../../providers/learning_provider.dart';
import '../../theme/duolingo_theme.dart';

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
        const SnackBar(content: Text('Could not enroll. Try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final lp = context.watch<LearningProvider>();
    final courses = lp.courses;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: LayoutBuilder(builder: (context, constraints) {
          final wide = constraints.maxWidth >= 700;
          final crossCount = wide ? 3 : 2;

          return Column(
            children: [
              // Header
              Padding(
                padding: EdgeInsets.fromLTRB(
                  wide ? 40 : 24,
                  wide ? 32 : 24,
                  wide ? 40 : 24,
                  16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.fromOnboarding)
                      Row(
                        children: [
                          IconButton(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.arrow_back_rounded,
                                color: DuoPalette.neutral500),
                            splashRadius: 22,
                          ),
                        ],
                      ),
                    const Text(
                      'Choose a course',
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.8,
                        color: DuoPalette.neutral700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'What would you like to learn?',
                      style: TextStyle(
                        fontSize: 15,
                        color: DuoPalette.neutral500,
                      ),
                    ),
                  ],
                ),
              ),

              // Grid
              Expanded(
                child: _loading
                    ? const Center(
                        child:
                            CircularProgressIndicator(color: DuoPalette.green),
                      )
                    : courses.isEmpty
                        ? const Center(
                            child: Text('No courses available.'),
                          )
                        : SingleChildScrollView(
                            padding: EdgeInsets.symmetric(
                              horizontal: wide ? 40 : 24,
                              vertical: 12,
                            ),
                            child: GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: crossCount,
                                mainAxisSpacing: 14,
                                crossAxisSpacing: 14,
                                childAspectRatio: 0.85,
                              ),
                              itemCount: courses.length,
                              itemBuilder: (context, i) {
                                final c = courses[i];
                                final busy = _busyIndex == i;
                                return _CourseTile(
                                  icon: c.icon,
                                  title: c.name,
                                  language: c.language,
                                  busy: busy,
                                  onTap: busy ? null : () => _pick(c.id, i),
                                );
                              },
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
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: const EdgeInsets.all(16),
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
        child: busy
            ? const Center(
                child: CircularProgressIndicator(color: DuoPalette.green),
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(icon, style: const TextStyle(fontSize: 56)),
                  const SizedBox(height: 12),
                  Text(
                    language.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.4,
                      color: DuoPalette.neutral500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      color: DuoPalette.neutral700,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
