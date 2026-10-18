import '../../widgets/brand/erydu_icons.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';
import '../../providers/gamification_provider.dart';
import '../../core/i18n/l10n.dart';

class GemStoreScreen extends StatefulWidget {
  const GemStoreScreen({super.key});

  @override
  State<GemStoreScreen> createState() => _GemStoreScreenState();
}

class _GemStoreScreenState extends State<GemStoreScreen> {
  bool _buying = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<GamificationProvider>().loadSummary(force: true);
    });
  }

  Future<void> _buy(String item, String label) async {
    if (_buying) return;
    setState(() => _buying = true);

    final gp = context.read<GamificationProvider>();
    final res = await gp.spendGems(item);

    if (!mounted) return;
    setState(() => _buying = false);
    final c = DbColors.of(context);

    final messenger = ScaffoldMessenger.of(context);
    if (res['success'] == true) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(context.t('ui.unlocked', {'v0': (label).toString()})),
          backgroundColor: c.success,
        ),
      );
    } else {
      final err = res['error'] ?? context.t('auto.failed');
      final msg = err == 'not_enough_gems'
          ? context.t('shop.notEnough')
          : err.toString();
      messenger.showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: c.danger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(title: Text(context.t('auto.gem_store'))),
      body: SafeArea(
        child: Consumer<GamificationProvider>(
          builder: (context, gp, _) {
            final s = gp.summary;

            if (gp.loadingSummary && s == null) {
              return const Padding(
                padding: EdgeInsets.all(DbSpace.x5),
                child: DbListSkeleton(rows: 3, showAvatar: true),
              );
            }

            if (gp.error != null && s == null) {
              return DbEmptyState(
                icon: LucideIcons.wifiOff,
                title: context.t('auto.couldnt_load_the_gem_store'),
                body: gp.error,
                actionLabel: context.t('common.retry'),
                onAction: () => gp.loadSummary(force: true),
              );
            }

            return LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 900;
                return SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: wide ? DbSpace.x10 : DbSpace.x5,
                    vertical: wide ? DbSpace.x8 : DbSpace.x5,
                  ),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 800),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (s != null)
                            Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: DbPill(
                                label: '${s.gems}',
                                icon: LucideIcons.gem,
                                color: c.info,
                                filled: true,
                              ),
                            ),
                          const SizedBox(height: DbSpace.x3),
                          Text(context.t('nav.gamification'),
                              style: DbType.heading.copyWith(color: c.text)),
                          const SizedBox(height: DbSpace.x1 + 2),
                          Text(
                            context
                                .t('auto.use_gems_for_power_ups_and_shortcuts'),
                            style: DbType.body.copyWith(color: c.textMuted),
                          ),
                          const SizedBox(height: DbSpace.x6),
                          _StoreItem(
                            icon: '❄️',
                            name: context.t('shop.streakFreeze'),
                            desc: context.t(
                                'auto.protect_your_streak_for_one_missed_day'),
                            price: 50,
                            canAfford: (s?.gems ?? 0) >= 50,
                            buying: _buying,
                            onBuy: () => _buy('streak_freeze', 'Streak Freeze'),
                          ),
                          const SizedBox(height: DbSpace.x3),
                          _StoreItem(
                            icon: '❤️',
                            name: context.t('auto.heart_refill'),
                            desc:
                                context.t('auto.restore_all_hearts_instantly'),
                            price: 30,
                            canAfford: (s?.gems ?? 0) >= 30,
                            buying: _buying,
                            onBuy: () => _buy(
                                'heart_refill', context.t('auto.heart_refill')),
                          ),
                          const SizedBox(height: DbSpace.x3),
                          _StoreItem(
                            icon: '💡',
                            name: context.t('auto.hint_pack'),
                            desc: context
                                .t('auto.get_5_hints_to_use_during_exercises'),
                            price: 20,
                            canAfford: (s?.gems ?? 0) >= 20,
                            buying: _buying,
                            onBuy: () =>
                                _buy('hint_pack', context.t('auto.hint_pack')),
                          ),
                          const SizedBox(height: DbSpace.x6),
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

class _StoreItem extends StatelessWidget {
  const _StoreItem({
    required this.icon,
    required this.name,
    required this.desc,
    required this.price,
    required this.canAfford,
    required this.onBuy,
    this.buying = false,
  });
  final String icon;
  final String name;
  final String desc;
  final int price;
  final bool canAfford;
  final VoidCallback onBuy;
  final bool buying;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return DbCard(
      padding: const EdgeInsets.all(DbSpace.x4),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: c.info.withValues(alpha: 0.10),
              borderRadius: DbRadius.rLg,
            ),
            child: Center(
              child: EryduBadgeIcon(icon, size: 32),
            ),
          ),
          const SizedBox(width: DbSpace.x4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: DbType.title.copyWith(color: c.text)),
                const SizedBox(height: 3),
                Text(desc, style: DbType.caption.copyWith(color: c.textMuted)),
                const SizedBox(height: DbSpace.x2),
                Row(
                  children: [
                    Icon(LucideIcons.gem, size: 14, color: c.info),
                    const SizedBox(width: 4),
                    Text(
                      '$price',
                      style: DbType.caption.copyWith(
                        color: c.text,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: DbSpace.x3),
          DbButton(
            label: context.t('shop.buy'),
            size: DbButtonSize.sm,
            loading: buying,
            onPressed: (canAfford && !buying) ? onBuy : null,
          ),
        ],
      ),
    );
  }
}
