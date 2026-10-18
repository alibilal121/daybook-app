import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:daybook_app/widgets/db/db_shimmer_loading.dart';
import 'package:provider/provider.dart';

import '../../providers/locale_provider.dart';
import '../../theme/app_theme.dart';
import '../../core/i18n/l10n.dart';

class LanguageScreen extends StatelessWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);

    return Scaffold(
      backgroundColor: p.paper,
      body: SafeArea(
        child: Consumer<LocaleProvider>(
          builder: (context, loc, _) {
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
                      constraints: const BoxConstraints(maxWidth: 640),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              _backButton(p, () => Navigator.pop(context)),
                              const SizedBox(width: 8),
                              Text(
                                context.t('settings.language').toUpperCase(),
                                style: AppText.dateLine(p.slate),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          Text(
                            context.t('settings.language'),
                            style: AppText.sectionTitle(p.ink),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            context.t('auto.choose_your_interface_language'),
                            style: AppText.body(p.slate),
                          ),
                          const SizedBox(height: 28),
                          ...loc.languages.map((lang) {
                            final isSelected = lang.code == loc.current.code;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: GestureDetector(
                                onTap: () async {
                                  if (isSelected) return;
                                  await loc.setLanguage(lang.code);
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(18),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? p.primary.withValues(alpha: 0.08)
                                        : p.surface,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border(
                                      top: BorderSide(
                                        color: isSelected ? p.primary : p.line,
                                        width: 2,
                                      ),
                                      left: BorderSide(
                                        color: isSelected ? p.primary : p.line,
                                        width: 2,
                                      ),
                                      right: BorderSide(
                                        color: isSelected ? p.primary : p.line,
                                        width: 2,
                                      ),
                                      bottom: BorderSide(
                                        color: isSelected ? p.primary : p.line,
                                        width: 4,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 56,
                                        height: 56,
                                        decoration: BoxDecoration(
                                          color: p.line.withValues(alpha: 0.5),
                                          borderRadius:
                                              BorderRadius.circular(14),
                                        ),
                                        child: Center(
                                          child: Text(
                                            lang.flag,
                                            style:
                                                const TextStyle(fontSize: 30),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              lang.nativeName,
                                              style: TextStyle(
                                                fontSize: 17,
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: -0.3,
                                                color: p.ink,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${lang.name} · ${lang.direction.toUpperCase()}',
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                color: p.slate,
                                              ),
                                            ),
                                            if (lang.code == 'fr') ...[
                                              const SizedBox(height: 5),
                                              Text(
                                                loc.current.code == 'ar'
                                                    ? 'الترجمة الفرنسية غير مكتملة؛ ستظهر بعض العبارات بالإنجليزية.'
                                                    : context.t('ui.french_translation_is_still_in_progress_some_labels_appear_in_englis'),
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  color: p.slate,
                                                  height: 1.4,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                      if (isSelected)
                                        Container(
                                          padding: const EdgeInsets.all(4),
                                          decoration: BoxDecoration(
                                            color: p.primary,
                                            shape: BoxShape.circle,
                                          ),
                                          child: Icon(
                                            LucideIcons.check,
                                            color: p.onPrimary,
                                            size: 18,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),
                          const SizedBox(height: 32),
                          if (loc.loading)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 20),
                              child: Center(
                                child: DbPageShimmer(rows: 8),
                              ),
                            ),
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

  Widget _backButton(AppPalette p, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: p.line, width: 2),
          ),
          child: Icon(LucideIcons.arrowLeft, color: p.ink, size: 22),
        ),
      ),
    );
  }
}
