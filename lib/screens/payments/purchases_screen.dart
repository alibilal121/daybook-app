import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:daybook_app/theme/tokens.dart';
import 'package:daybook_app/widgets/db/db_skeleton.dart';
import 'package:provider/provider.dart';
import 'package:daybook_app/widgets/db/db.dart';

import '../../providers/payment_provider.dart';

class PurchasesScreen extends StatefulWidget {
  const PurchasesScreen({super.key});
  @override
  State<PurchasesScreen> createState() => _PurchasesScreenState();
}

class _PurchasesScreenState extends State<PurchasesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PaymentProvider>().loadOrders();
    });
  }

  Color _statusColor(String s) {
    switch (s) {
      case 'paid':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'refunded':
        return Colors.blue;
      case 'failed':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Purchases')),
      body: Consumer<PaymentProvider>(
        builder: (context, p, _) {
          if (p.loading && p.orders.isEmpty) {
            return const Padding(padding: EdgeInsets.all(DbSpace.x5), child: DbListSkeleton(rows: 6));
          }
          if (p.orders.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(LucideIcons.wallet, size: 64, color: Colors.grey),
                    SizedBox(height: 16),
                    Text('No purchases yet', style: TextStyle(fontSize: 16)),
                    SizedBox(height: 8),
                    Text(
                      'Buy a course to unlock premium content.',
                      style: TextStyle(fontSize: 13, color: Colors.grey),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: p.loadOrders,
            child: ListView.separated(
              itemCount: p.orders.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final o = p.orders[i];
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor:
                        _statusColor(o.status).withValues(alpha: 0.15),
                    child: Icon(LucideIcons.receipt,
                        color: _statusColor(o.status), size: 20),
                  ),
                  title: Text(o.courseTitle ?? 'Course #${o.courseId}'),
                  subtitle: Text(
                    '${o.amountLabel} · ${o.status}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: Chip(
                    label: Text(o.status.toUpperCase(),
                        style: TextStyle(
                          fontSize: 10,
                          color: _statusColor(o.status),
                          fontWeight: FontWeight.bold,
                        )),
                    visualDensity: VisualDensity.compact,
                    backgroundColor:
                        _statusColor(o.status).withValues(alpha: 0.1),
                    side: BorderSide.none,
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
