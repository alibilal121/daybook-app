import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/gamification_provider.dart';
import '../../theme/daybook_theme.dart';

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

    final messenger = ScaffoldMessenger.of(context);
    if (res['success'] == true) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('$label unlocked!'),
          backgroundColor: Colors.green.shade700,
        ),
      );
    } else {
      final err = res['error'] ?? 'Failed';
      final msg = err == 'not_enough_gems' ? 'Not enough gems' : err.toString();
      messenger.showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = DaybookPalette.of(context);

    return Scaffold(
      backgroundColor: p.paper,
      body: SafeArea(
        child: Consumer<GamificationProvider>(
          builder: (context, gp, _) {
            final s = gp.summary;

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
                              IconButton(
                                onPressed: () => Navigator.pop(context),
                                icon: Icon(Icons.arrow_back_rounded,
                                    color: p.ink),
                                splashRadius: 22,
                              ),
                              const SizedBox(width: 4),
                              Text('GEM STORE',
                                  style: DaybookText.dateLine(p.slate)),
                              const Spacer(),
                              if (s != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: DaybookTracks.health
                                        .withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Text('💎',
                                          style: TextStyle(fontSize: 16)),
                                      const SizedBox(width: 6),
                                      Text(
                                        '${s.gems}',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                          color: p.ink,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text('SPEND YOUR GEMS',
                              style: DaybookText.dateLine(p.slate)),
                          const SizedBox(height: 10),
                          Text('Rewards',
                              style: DaybookText.sectionTitle(p.ink)),
                          const SizedBox(height: 6),
                          Text(
                            'Use gems for power-ups and shortcuts.',
                            style: DaybookText.body(p.slate),
                          ),
                          const SizedBox(height: 24),
                          _StoreItem(
                            icon: '❄️',
                            name: 'Streak Freeze',
                            desc: 'Protect your streak for one missed day.',
                            price: 50,
                            palette: p,
                            canAfford: (s?.gems ?? 0) >= 50,
                            onBuy: () => _buy('streak_freeze', 'Streak Freeze'),
                          ),
                          const SizedBox(height: 12),
                          _StoreItem(
                            icon: '❤️',
                            name: 'Heart Refill',
                            desc: 'Restore all hearts instantly.',
                            price: 30,
                            palette: p,
                            canAfford: (s?.gems ?? 0) >= 30,
                            onBuy: () => _buy('heart_refill', 'Heart Refill'),
                          ),
                          const SizedBox(height: 12),
                          _StoreItem(
                            icon: '💡',
                            name: 'Hint Pack',
                            desc: 'Get 5 hints to use during exercises.',
                            price: 20,
                            palette: p,
                            canAfford: (s?.gems ?? 0) >= 20,
                            onBuy: () => _buy('hint_pack', 'Hint Pack'),
                          ),
                          const SizedBox(height: 24),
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
    required this.palette,
    required this.onBuy,
  });
  final String icon;
  final String name;
  final String desc;
  final int price;
  final bool canAfford;
  final DaybookPalette palette;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.line),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: DaybookTracks.health.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Text(icon, style: const TextStyle(fontSize: 24)),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                    color: palette.ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  desc,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: palette.slate,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Text('💎', style: TextStyle(fontSize: 13)),
                    const SizedBox(width: 4),
                    Text(
                      '$price',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: palette.ink,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 90,
            height: 40,
            child: ElevatedButton(
              onPressed: canAfford ? onBuy : null,
              style: ElevatedButton.styleFrom(
                elevation: 0,
                backgroundColor: palette.pine,
                foregroundColor: Colors.white,
                disabledBackgroundColor: palette.line,
                disabledForegroundColor: palette.slate,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: EdgeInsets.zero,
              ),
              child: const Text(
                'BUY',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
