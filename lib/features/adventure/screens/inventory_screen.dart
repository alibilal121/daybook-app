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

/// Native port of React's Inventory.jsx.
///
/// The satchel. Every artifact the student has collected, styled with
/// its rarity bar and a colored icon halo. Rarity and item-type maps
/// are ported verbatim from the JSX.
class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});
  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  List<Map<String, dynamic>>? _items;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final api = AdventureApi(context.read<ApiClient>());
      final items = await api.getInventory();
      if (mounted) {
        setState(() {
          _items = items;
          _error = null;
        });
      }
    } catch (e) {
      debugPrint('inventory load: $e');
      if (!mounted) return;
      if (_items == null) {
        // First load failed — show a full error state with retry.
        setState(() => _error = e.toString());
      } else {
        // Refresh failed — keep showing the previously loaded items.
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
    final items = _items;

    if (_error != null && items == null) {
      return AdventureScaffold(
        appBar: AdventureAppBar(title: Text(isAr ? 'الحقيبة' : context.t('adv.satchel'))),
        body: DbEmptyState(
          icon: LucideIcons.wifiOff,
          title: isAr ? 'تعذر التحميل' : context.t('auto.couldnt_load_satchel'),
          body: _error,
          actionLabel: isAr ? 'حاول مجدداً' : context.t('common.retry'),
          onAction: () {
            setState(() => _error = null);
            _load();
          },
        ),
      );
    }

    if (items == null) {
      return AdventureScaffold(
        appBar: AdventureAppBar(title: Text(isAr ? 'الحقيبة' : context.t('adv.satchel'))),
        body: const Padding(
          padding: EdgeInsets.all(DbSpace.x5),
          child: DbListSkeleton(rows: 4),
        ),
      );
    }

    final totalCount = items.fold<int>(
      0,
      (a, b) => a + ((b['quantity'] as num?)?.toInt() ?? 1),
    );

    return AdventureScaffold(
      appBar: AdventureAppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              isAr ? 'الحقيبة' : context.t('adv.satchel'),
              style: DbType.title.copyWith(color: c.text),
            ),
            Text(
              '${items.length} ${isAr ? "عنصر" : "items"} · '
              '$totalCount ${isAr ? "إجمالي" : "total"}',
              style: DbType.caption.copyWith(color: c.textMuted),
            ),
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: items.isEmpty
            ? ListView(
                padding: const EdgeInsets.all(DbSpace.x5),
                children: [
                  const SizedBox(height: DbSpace.x10),
                  DbEmptyState(
                    icon: LucideIcons.backpack,
                    title: isAr ? 'حقيبتك فارغة' : context.t('adv.satchelEmpty'),
                    body: isAr
                        ? 'أكمل المهام لتحصل على القطع'
                        : context.t('auto.complete_quests_to_earn_artifacts'),
                  ),
                ],
              )
            : GridView.builder(
                padding: const EdgeInsets.fromLTRB(
                    DbSpace.x4, DbSpace.x3, DbSpace.x4, DbSpace.x8),
                gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: DbSpace.x3,
                  mainAxisSpacing: DbSpace.x3,
                  childAspectRatio: 0.72,
                ),
                itemCount: items.length,
                itemBuilder: (_, i) => _ItemCard(
                  item: items[i],
                  isAr: isAr,
                ),
              ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  Rarity + type maps — ported verbatim from Inventory.jsx
// ═══════════════════════════════════════════════════════════════════
class _Rarity {
  final Color color;
  final String labelEn;
  final String labelAr;
  const _Rarity(this.color, this.labelEn, this.labelAr);
}

const _rarity = <String, _Rarity>{
  'common':    _Rarity(Color(0xFF9CA3AF), 'Common',    'عادي'),
  'uncommon':  _Rarity(Color(0xFF10B981), 'Uncommon',  'غير شائع'),
  'rare':      _Rarity(Color(0xFF3B82F6), 'Rare',      'نادر'),
  'epic':      _Rarity(Color(0xFF8B5CF6), 'Epic',      'ملحمي'),
  'legendary': _Rarity(Color(0xFFF59E0B), 'Legendary', 'أسطوري'),
};

const _typeEmoji = <String, String>{
  'artifact': '\u{1F3FA}',   // 🏺
  'coin':     '\u{1FA99}',   // 🪙
  'key':      '\u{1F5DD}',   // 🗝
  'scroll':   '\u{1F4DC}',   // 📜
  'weapon':   '\u{2694}',    // ⚔
  'book':     '\u{1F4D6}',   // 📖
  'gem':      '\u{1F48E}',   // 💎
};

// ═══════════════════════════════════════════════════════════════════
//  One item card — rarity bar, icon halo, titles, footer
// ═══════════════════════════════════════════════════════════════════
class _ItemCard extends StatelessWidget {
  const _ItemCard({required this.item, required this.isAr});
  final Map<String, dynamic> item;
  final bool isAr;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final rarityKey = (item['rarity'] ?? 'common').toString();
    final r = _rarity[rarityKey] ?? _rarity['common']!;
    final emoji =
        _typeEmoji[item['item_type']?.toString()] ?? '\u2726'; // ✦
    final titleEn = (item['title_en'] ?? '').toString();
    final titleAr = (item['title_ar'] ?? '').toString();
    final quantity = (item['quantity'] as num?)?.toInt() ?? 1;

    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(DbRadius.lg),
        border: Border.all(color: c.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Rarity bar at the very top — transparent → color → transparent
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 3,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    r.color.withValues(alpha: 0.0),
                    r.color,
                    r.color.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(
                DbSpace.x4, DbSpace.x4, DbSpace.x4, DbSpace.x3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Icon halo
                Center(
                  child: Container(
                    width: 88,
                    height: 88,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          r.color.withValues(alpha: 0.14),
                          r.color.withValues(alpha: 0.0),
                        ],
                        stops: const [0.0, 0.70],
                      ),
                      border: Border.all(
                        color: r.color.withValues(alpha: 0.33),
                      ),
                    ),
                    child: Text(
                      emoji,
                      style: const TextStyle(fontSize: 40),
                    ),
                  ),
                ),
                const SizedBox(height: DbSpace.x3),

                // English title
                Text(
                  titleEn,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: DbType.title.copyWith(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                    color: c.text,
                    height: 1.25,
                  ),
                ),

                // Arabic title
                if (titleAr.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Directionality(
                    textDirection: TextDirection.rtl,
                    child: Text(
                      titleAr,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: DbType.caption.copyWith(
                        fontSize: 13.5,
                        color: c.textMuted,
                      ),
                    ),
                  ),
                ],

                const Spacer(),

                // Footer — divider, rarity label, quantity chip
                Container(
                  margin: const EdgeInsets.only(top: DbSpace.x2),
                  padding: const EdgeInsets.only(top: DbSpace.x3),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(color: c.border),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          (isAr ? r.labelAr : r.labelEn).toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: DbType.label.copyWith(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.6,
                            color: r.color,
                          ),
                        ),
                      ),
                      if (quantity > 1)
                        DbPill(
                          label: '\u00D7$quantity',
                          color: c.warning,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
