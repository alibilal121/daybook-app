import 'package:flutter/material.dart';
import 'package:daybook_app/theme/tokens.dart';
import 'package:daybook_app/widgets/db/db_skeleton.dart';
import 'package:provider/provider.dart';
import '../../../core/api/api_client.dart';
import '../services/adventure_api.dart';

const _rarityColor = {
  'common':    Color(0xFFF4F4F5),
  'uncommon':  Color(0xFFECFDF5),
  'rare':      Color(0xFFEFF6FF),
  'epic':      Color(0xFFF5F3FF),
  'legendary': Color(0xFFFEF3C7),
};

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});
  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  List<Map<String, dynamic>>? _items;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final api = AdventureApi(context.read<ApiClient>());
    final items = await api.getInventory();
    if (mounted) setState(() => _items = items);
  }

  @override
  Widget build(BuildContext context) {
    if (_items == null) {
      return const Scaffold(body: Center(child: const DbSkeletonBox(width: 24, height: 24, radius: DbRadius.sm)));
    }
    if (_items!.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('🎒 Inventory')),
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('📦', style: TextStyle(fontSize: 64)),
              SizedBox(height: 12),
              Text('Empty inventory', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              SizedBox(height: 8),
              Text('Complete quests and explore locations.', style: TextStyle(color: Colors.grey)),
            ],
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('🎒 Inventory')),
      body: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.9,
        ),
        itemCount: _items!.length,
        itemBuilder: (_, i) {
          final it = _items![i];
          final bg = _rarityColor[it['rarity']] ?? _rarityColor['common']!;
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade300, width: 2),
            ),
            child: Column(
              children: [
                const Text('🏺', style: TextStyle(fontSize: 44)),
                const SizedBox(height: 8),
                Text(it['title_en'] ?? '',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    textAlign: TextAlign.center),
                if (it['title_ar'] != null)
                  Text(it['title_ar'], style: const TextStyle(fontSize: 11, color: Colors.grey)),
                const Spacer(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(it['rarity'].toString().toUpperCase(),
                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey)),
                    if ((it['quantity'] as num?) != null && (it['quantity'] as num) > 1)
                      Text('×${it['quantity']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
