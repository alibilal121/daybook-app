import 'package:flutter/material.dart';
import 'package:daybook_app/theme/tokens.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';
import '../../providers/gamification_provider.dart';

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
          content: Text('$label unlocked!'),
          backgroundColor: c.success,
        ),
      );
    } else {
      final err = res['error'] ?? 'Failed';
      final msg = err == 'not_enough_gems' ? 'Not enough gems' : err.toString();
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
      appBar: AppBar(title: const Text('Gem store')),
      body: SafeArea(
        child: Consumer<GamificationProvider>(
          builder: (context, gp, _) {
            final s = gp.summary;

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
                          Text('Rewards', style: DbType.heading.copyWith(color: c.text)),
                          const SizedBox(height: DbSpace.x1 + 2),
                          Text(
                            'Use gems for power-ups and shortcuts.',
                            style: DbType.body.copyWith(color: c.textMuted),
                          ),
                          const SizedBox(height: DbSpace.x6),
                          _StoreItem(
                            icon: '❄️',
                            name: 'Streak Freeze',
                            desc: 'Protect your streak for one missed day.',
                            price: 50,
                            canAfford: (s?.gems ?? 0) >= 50,
                            onBuy: () => _buy('streak_freeze', 'Streak Freeze'),
                          ),
                          const SizedBox(height: DbSpace.x3),
                          _StoreItem(
                            icon: '❤️',
                            name: 'Heart Refill',
                            desc: 'Restore all hearts instantly.',
                            price: 30,
                            canAfford: (s?.gems ?? 0) >= 30,
                            onBuy: () => _buy('heart_refill', 'Heart Refill'),
                          ),
                          const SizedBox(height: DbSpace.x3),
                          _StoreItem(
                            icon: '💡',
                            name: 'Hint Pack',
                            desc: 'Get 5 hints to use during exercises.',
                            price: 20,
                            canAfford: (s?.gems ?? 0) >= 20,
                            onBuy: () => _buy('hint_pack', 'Hint Pack'),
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
  });
  final String icon;
  final String name;
  final String desc;
  final int price;
  final bool canAfford;
  final VoidCallback onBuy;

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
              child: Text(icon, style: const TextStyle(fontSize: 24)),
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
            label: 'Buy',
            size: DbButtonSize.sm,
            onPressed: canAfford ? onBuy : null,
          ),
        ],
      ),
    );
  }
}
