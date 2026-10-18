import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../../models/course.dart';
import '../../providers/learn_path_provider.dart';
import '../../providers/learning_provider.dart';
import '../../core/i18n/l10n.dart';
import '../dashboard/dashboard_screen.dart' show dashboardTabRequest;

/// Native port of React's pages/onboarding/LanguagePicker.jsx.
///
/// One language per row with a flag emoji and a selected state.
/// "Start learning" persists the choice (learning_lang + learning_course_id)
/// then pops back to the shell's Learn tab, which renders the matching
/// course's unit path embedded — the same state CoursesScreen picks up
/// on the next cold start.
class LanguagePickerScreen extends StatefulWidget {
  const LanguagePickerScreen({super.key, this.fromOnboarding = false});
  final bool fromOnboarding;

  @override
  State<LanguagePickerScreen> createState() => _LanguagePickerScreenState();
}

const _flags = <String, String>{
  'Chinese': '🇨🇳',
  'Mandarin': '🇨🇳',
  'Spanish': '🇪🇸',
  'French': '🇫🇷',
  'German': '🇩🇪',
  'Italian': '🇮🇹',
  'Japanese': '🇯🇵',
  'Korean': '🇰🇷',
  'Arabic': '🇸🇦',
  'Turkish': '🇹🇷',
  'English': '🇬🇧',
  'Russian': '🇷🇺',
  'Portuguese': '🇵🇹',
  'Hindi': '🇮🇳',
};

class _LanguagePickerScreenState extends State<LanguagePickerScreen> {
  bool _loading = true;
  String? _selected;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final lp = context.read<LearningProvider>();
      await lp.loadCourses(force: true);
      if (!mounted) return;
      // Pre-select the persisted language, if any.
      setState(() {
        _selected = lp.learningLang;
        _loading = false;
      });
    });
  }

  /// React: get a list of unique languages from all courses.
  List<String> _languages(List<Course> courses) {
    final out = <String>[];
    for (final c in courses) {
      final lang = c.language.trim();
      if (lang.isEmpty) continue;
      if (!out.contains(lang)) out.add(lang);
    }
    return out;
  }

  Future<void> _confirm() async {
    if (_selected == null || _saving) return;
    setState(() => _saving = true);

    final lp = context.read<LearningProvider>();
    final lpv = context.read<LearnPathProvider>();

    try {
      // 1. Persist the language choice.
      await lp.setLearningLang(_selected);

      // 2. Resume an existing course from the account on any device.
      var savedCourseId = lp.learningCourseId;
      if (savedCourseId == null || savedCourseId.isEmpty) {
        try {
          final response = await lp.api.get('/enrollment/enrolled');
          final entries = response.data is Map
              ? (response.data['enrolled'] as List? ?? [])
              : const [];
          for (final entry in entries) {
            if (entry is Map &&
                entry['language'] == _selected &&
                entry['course_id'] != null) {
              savedCourseId = entry['course_id'].toString();
              break;
            }
          }
        } catch (error) {
          debugPrint('Saved course lookup unavailable: $error');
        }
      }
      if (savedCourseId != null && savedCourseId.isNotEmpty) {
        await lp.setLearningCourseId(savedCourseId);
        if (!mounted) return;
        dashboardTabRequest.value = '/learn';
        Navigator.of(context).popUntil((route) => route.isFirst);
        return;
      }

      // Otherwise find the first course for a new language.
      Course? match;
      for (final c in lp.courses) {
        if (c.language == _selected) {
          match = c;
          break;
        }
      }

      if (match == null) {
        if (!mounted) return;
        dashboardTabRequest.value = '/learn';
        Navigator.of(context).popUntil((route) => route.isFirst);
        return;
      }

      // 3. Persist the course id.
      await lp.setLearningCourseId(match.id);

      // 4. Keep the legacy enrollment path working if it exists — the
      //    older LearnPathProvider system may still have consumers.
      try {
        await lpv.enroll(match.id);
      } catch (_) {/* non-fatal */}

      if (!mounted) return;
      // 5. Land back on the shell's Learn tab instead of pushing a
      //    separate fullscreen course route — CoursesScreen already
      //    watches learningCourseId and renders this course's unit path
      //    embedded (app bar + floating bottom nav stay visible) the
      //    moment it's set, so popping back to the shell is enough.
      dashboardTabRequest.value = '/learn';
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t('auto.failed_to_save_language'))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final lp = context.watch<LearningProvider>();
    final languages = _languages(lp.courses);
    final isAr = Localizations.localeOf(context).languageCode == 'ar';

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: DbSpace.x5,
              vertical: DbSpace.x8,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── Brand mark ──────────────────────────────
                  Center(
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: c.primary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: const Text(
                        'D',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: DbSpace.x5),

                  // ── Title + subtitle ────────────────────────
                  Text(
                    widget.fromOnboarding
                        ? context.t('ui.what_do_you_want_to_learn')
                        : (isAr
                            ? 'غيّر لغة التعلّم'
                            : 'Change learning language'),
                    textAlign: TextAlign.center,
                    style: DbType.heading.copyWith(
                      color: c.text,
                      fontSize: 24,
                    ),
                  ),
                  const SizedBox(height: DbSpace.x2),
                  Text(
                    widget.fromOnboarding
                        ? context.t('ui.pick_a_language_to_begin_you_can_switch_later')
                        : (isAr
                            ? 'اختر لغة جديدة للدراسة.'
                            : 'Pick a new language to study.'),
                    textAlign: TextAlign.center,
                    style: DbType.body.copyWith(color: c.textMuted),
                  ),
                  const SizedBox(height: DbSpace.x6),

                  // ── Language list ───────────────────────────
                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: DbSpace.x8),
                      child: DbListSkeleton(rows: 4, showAvatar: true),
                    )
                  else if (languages.isEmpty)
                    DbEmptyState(
                      icon: LucideIcons.graduationCap,
                      title: context.t('auto.no_courses_available'),
                    )
                  else
                    Column(
                      children: [
                        for (final lang in languages)
                          Padding(
                            padding:
                                const EdgeInsets.only(bottom: DbSpace.x2 + 2),
                            child: _LanguageCard(
                              language: lang,
                              flag: _flags[lang] ?? '🌐',
                              selected: _selected == lang,
                              onTap: () => setState(() => _selected = lang),
                            ),
                          ),
                      ],
                    ),

                  const SizedBox(height: DbSpace.x6),

                  // ── Actions ─────────────────────────────────
                  SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      onPressed:
                          (_selected == null || _saving) ? null : _confirm,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: c.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: _saving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                                valueColor:
                                    AlwaysStoppedAnimation(Colors.white),
                              ),
                            )
                          : Text(
                              widget.fromOnboarding
                                  ? context.t('setup.finish')
                                  : (isAr ? 'حفظ' : 'Save'),
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.3,
                              ),
                            ),
                    ),
                  ),

                  if (!widget.fromOnboarding) ...[
                    const SizedBox(height: DbSpace.x2 + 2),
                    SizedBox(
                      height: 48,
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: c.surface,
                          foregroundColor: c.text,
                          side: BorderSide(color: c.border),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          context.t('common.cancel'),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  One language card — matches React's <button> per-language
// ═══════════════════════════════════════════════════════════════════
class _LanguageCard extends StatelessWidget {
  const _LanguageCard({
    required this.language,
    required this.flag,
    required this.selected,
    required this.onTap,
  });

  final String language;
  final String flag;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final accent = c.primary;
    final selectedBg = accent.withValues(alpha: 0.10);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(DbSpace.x4),
          decoration: BoxDecoration(
            color: selected ? selectedBg : c.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? accent : c.border,
              width: 2,
            ),
          ),
          child: Row(
            children: [
              Text(
                flag,
                style: const TextStyle(fontSize: 28, height: 1.0),
              ),
              const SizedBox(width: DbSpace.x4),
              Expanded(
                child: Text(
                  language,
                  style: DbType.title.copyWith(
                    color: selected ? accent : c.text,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (selected)
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: accent,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    LucideIcons.check,
                    size: 14,
                    color: Colors.white,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
