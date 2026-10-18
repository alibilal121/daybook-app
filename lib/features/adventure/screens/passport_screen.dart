import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/api/api_client.dart';
import '../../../core/i18n/l10n.dart';
import '../../../providers/locale_provider.dart';
import '../../../widgets/db/db.dart';
import '../services/adventure_api.dart';
import '../widgets/adventure_scaffold.dart';
import '../widgets/adventure_app_bar.dart';

/// Native port of React's Passport.jsx.
///
/// Every enrolled book, unlocked or locked. Master progress panel at
/// the top, then a card per location with an order badge, gem icon,
/// English + Arabic titles and the location's fact text.
class PassportScreen extends StatefulWidget {
  const PassportScreen({super.key});
  @override
  State<PassportScreen> createState() => _PassportScreenState();
}

class _PassportScreenState extends State<PassportScreen> {
  List<Map<String, dynamic>>? _rows;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final api = AdventureApi(context.read<ApiClient>());
      final rows = await api.getPassport();
      if (mounted) {
        setState(() {
          _rows = rows;
          _error = null;
        });
      }
    } catch (e) {
      debugPrint('passport load: $e');
      if (!mounted) return;
      if (_rows == null) {
        // First load failed — show a full error state with retry.
        setState(() => _error = e.toString());
      } else {
        // Refresh failed — keep showing the previously loaded rows.
        final isAr =
            context.read<LocaleProvider>().locale.languageCode == 'ar';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isAr
                ? 'تعذر التحديث. يتم عرض بيانات محفوظة.'
                : context.t('auto.couldnt_refresh_showing_saved_data')),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final isAr = context.watch<LocaleProvider>().locale.languageCode == 'ar';
    final rows = _rows;

    if (_error != null && rows == null) {
      return AdventureScaffold(
        appBar: AdventureAppBar(
          title: Text(isAr ? 'جواز السفر' : context.t('adv.passport')),
        ),
        body: DbEmptyState(
          icon: LucideIcons.wifiOff,
          title: isAr ? 'تعذر التحميل' : context.t('auto.couldnt_load_passport'),
          body: _error,
          actionLabel: isAr ? 'حاول مجدداً' : context.t('common.retry'),
          onAction: () {
            setState(() => _error = null);
            _load();
          },
        ),
      );
    }

    if (rows == null) {
      return AdventureScaffold(
        appBar: AdventureAppBar(
          title: Text(isAr ? 'جواز السفر' : context.t('adv.passport')),
        ),
        body: const Padding(
          padding: EdgeInsets.all(DbSpace.x5),
          child: DbListSkeleton(rows: 4),
        ),
      );
    }

    final unlockedCount = rows.where((r) => r['unlocked'] == true).length;
    final total = rows.length;
    final pct = total == 0 ? 0 : ((unlockedCount / total) * 100).round();

    return AdventureScaffold(
      appBar: AdventureAppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              isAr ? 'جواز السفر' : context.t('adv.passport'),
              style: DbType.title.copyWith(color: c.text),
            ),
            Text(
              isAr
                  ? 'اكتشفت $unlockedCount من $total'
                  : context.t('ui.discovered_of', {'v0': (unlockedCount).toString(), 'v1': (total).toString()}),
              style: DbType.caption.copyWith(color: c.textMuted),
            ),
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
              DbSpace.x4, DbSpace.x3, DbSpace.x4, DbSpace.x8),
          children: [
            // ── Master progress panel ──
            DbCard(
                glass: true,
              padding: const EdgeInsets.all(DbSpace.x4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      DbPill(
                        label: '$pct%',
                        color: c.warning,
                        filled: true,
                      ),
                      const SizedBox(width: DbSpace.x3),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: LinearProgressIndicator(
                            value: pct / 100.0,
                            minHeight: 4,
                            backgroundColor:
                                c.warning.withValues(alpha: 0.10),
                            valueColor: AlwaysStoppedAnimation(c.warning),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: DbSpace.x3),
                  Text(
                    isAr
                        ? 'افتح المزيد من المواقع بإكمال الدروس'
                        : context.t('auto.unlock_more_locations_by_completing_lessons'),
                    style: DbType.caption.copyWith(color: c.textMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: DbSpace.x5),

            if (total == 0)
              DbEmptyState(
                icon: LucideIcons.map,
                title: isAr ? 'لا مواقع بعد' : context.t('adv.noLocations'),
                body: isAr
                    ? 'أكمل دروسك لفتح المواقع'
                    : context.t('auto.complete_lessons_to_unlock_locations'),
              )
            else
              ...rows.map((r) => Padding(
                    padding: const EdgeInsets.only(bottom: DbSpace.x3),
                    child: _LocationCard(row: r, isAr: isAr),
                  )),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  One card — unlock order badge, gem icon, titles, fact
// ═══════════════════════════════════════════════════════════════════
class _LocationCard extends StatelessWidget {
  const _LocationCard({required this.row, required this.isAr});
  final Map<String, dynamic> row;
  final bool isAr;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final unlocked = row['unlocked'] == true;
    final titleEn = (row['title_en'] ?? '').toString();
    final titleAr = (row['title_ar'] ?? '').toString();
    final factEn = (row['fact_text_en'] ?? '').toString();
    final order = (row['unlock_order'] as num?)?.toInt() ?? 0;

    return Opacity(
      opacity: unlocked ? 1.0 : 0.55,
      child: DbCard(
                glass: true,
        padding: const EdgeInsets.fromLTRB(
            DbSpace.x4, DbSpace.x4, DbSpace.x4, DbSpace.x4),
        child: GestureDetector(
          onTap: unlocked
              ? () => Navigator.pushNamed(
                    context,
                    '/adventure/book',
                    arguments: {'bookId': row['id']?.toString()},
                  )
              : null,
          behavior: HitTestBehavior.opaque,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Gem icon
                  SizedBox(
                    width: 52,
                    height: 52,
                    child: Center(
                      child: Text(
                        unlocked ? '◆' : '🔒',
                        style: TextStyle(
                          fontSize: 34,
                          color: unlocked
                              ? c.warning
                              : c.textFaint.withValues(alpha: 0.6),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: DbSpace.x3),

                  // English title (serif-ish)
                  Text(
                    titleEn,
                    style: DbType.title.copyWith(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: unlocked ? c.warning : c.textMuted,
                    ),
                  ),
                  const SizedBox(height: 4),

                  // Arabic title
                  if (titleAr.isNotEmpty)
                    Directionality(
                      textDirection: TextDirection.rtl,
                      child: Text(
                        titleAr,
                        style: DbType.body.copyWith(
                          fontSize: 15,
                          color: unlocked ? c.text : c.textMuted,
                          height: 1.3,
                        ),
                      ),
                    ),

                  // Fact text
                  if (unlocked && factEn.isNotEmpty) ...[
                    const SizedBox(height: DbSpace.x3),
                    Divider(height: 1, color: c.border),
                    const SizedBox(height: DbSpace.x3),
                    Text(
                      factEn,
                      style: DbType.caption.copyWith(
                        color: c.textMuted,
                        height: 1.55,
                      ),
                    ),
                  ],
                ],
              ),

              // Unlock order badge — top right
              Positioned(
                top: 0,
                right: 0,
                child: Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: unlocked
                        ? LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              c.warning,
                              const Color(0xFFC9A15A),
                            ],
                          )
                        : null,
                    color:
                        unlocked ? null : c.warning.withValues(alpha: 0.10),
                    border: unlocked ? null : Border.all(color: c.border),
                  ),
                  child: Text(
                    '${order + 1}',
                    style: DbType.label.copyWith(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: unlocked ? Colors.white : c.warning,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
