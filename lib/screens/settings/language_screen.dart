import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:daybook_app/widgets/db/db_shimmer_loading.dart';
import 'package:provider/provider.dart';

import '../../providers/locale_provider.dart';
import '../../theme/app_theme.dart';

class LanguageScreen extends StatelessWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);

    return Scaffold(
      backgroundColor: Colors.white,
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
                              _backButton(() => Navigator.pop(context)),
                              const SizedBox(width: 8),
                              Text(
                                'LANGUAGE',
                                style: AppText.dateLine(p.slate),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'Language',
                            style: AppText.sectionTitle(p.ink),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Choose your interface language',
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
                                        ? AppColors.green
                                            .withValues(alpha: 0.08)
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border(
                                      top: BorderSide(
                                        color: isSelected
                                            ? AppColors.green
                                            : AppColors.neutral200,
                                        width: 2,
                                      ),
                                      left: BorderSide(
                                        color: isSelected
                                            ? AppColors.green
                                            : AppColors.neutral200,
                                        width: 2,
                                      ),
                                      right: BorderSide(
                                        color: isSelected
                                            ? AppColors.green
                                            : AppColors.neutral200,
                                        width: 2,
                                      ),
                                      bottom: BorderSide(
                                        color: isSelected
                                            ? AppColors.green
                                            : AppColors.neutral200,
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
                                          color: AppColors.neutral200
                                              .withValues(alpha: 0.5),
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
                                              style: const TextStyle(
                                                fontSize: 17,
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: -0.3,
                                                color: AppColors.neutral700,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${lang.name} · ${lang.direction.toUpperCase()}',
                                              style: const TextStyle(
                                                fontSize: 12.5,
                                                color: AppColors.neutral500,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (isSelected)
                                        Container(
                                          padding: const EdgeInsets.all(4),
                                          decoration: const BoxDecoration(
                                            color: AppColors.green,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            LucideIcons.check,
                                            color: Colors.white,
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
                                child: const DbPageShimmer(rows: 8),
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
          child: const Icon(LucideIcons.arrowLeft,
              color: AppColors.neutral700, size: 22),
        ),
      ),
    );
  }
}
