import 'package:flutter/material.dart';
import 'package:daybook_app/theme/tokens.dart';
import 'package:daybook_app/widgets/db/db_skeleton.dart';
import 'package:provider/provider.dart';
import '../../../core/api/api_client.dart';
import '../services/adventure_api.dart';

const _layerLabels = {
  'hair': 'Hair',
  'outfit_top': 'Top',
  'outfit_bottom': 'Bottom',
  'accessory': 'Accessory',
};

class AvatarCustomizeScreen extends StatefulWidget {
  const AvatarCustomizeScreen({super.key});
  @override
  State<AvatarCustomizeScreen> createState() => _AvatarCustomizeScreenState();
}

class _AvatarCustomizeScreenState extends State<AvatarCustomizeScreen> {
  Map<String, dynamic>? _avatar;
  List<Map<String, dynamic>> _cosmetics = [];
  int _gems = 0;
  String _tab = 'hair';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final api = AdventureApi(context.read<ApiClient>());
    try {
      final av = await api.myAvatar();
      final cos = await api.listAllCosmetics();
      // Fetch gems from gamification summary
      int gems = 0;
      try {
        final coreApi = context.read<ApiClient>();
        final r = await coreApi.get('/gamification/summary');
        gems = (r.data['gems'] as num?)?.toInt() ?? 0;
      } catch (_) {}
      if (mounted) {
        setState(() {
          _avatar = av;
          _cosmetics = cos;
          _gems = gems;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Load failed: $e')));
      }
    }
  }

  List<String> _ownedIds() {
    final raw = _avatar?['owned_cosmetic_ids'];
    if (raw == null) return [];
    if (raw is List) return raw.cast<String>();
    if (raw is String) {
      try {
        final decoded = raw.replaceAll('[', '').replaceAll(']', '').replaceAll('"', '').replaceAll(' ', '');
        return decoded.isEmpty ? [] : decoded.split(',');
      } catch (_) {}
    }
    return [];
  }

  String? _equippedFor(String layer) {
    switch (layer) {
      case 'hair': return _avatar?['equipped_hair_id'] as String?;
      case 'outfit_top': return _avatar?['equipped_top_id'] as String?;
      case 'outfit_bottom': return _avatar?['equipped_bottom_id'] as String?;
      case 'accessory': return _avatar?['equipped_accessory_id'] as String?;
    }
    return null;
  }

  Future<void> _equip(String layer, String? cosmeticId) async {
    setState(() => _saving = true);
    try {
      final api = AdventureApi(context.read<ApiClient>());
      // Build a full body: preserve other equipped, toggle this layer
      final isEquipped = _equippedFor(layer) == cosmeticId;
      final body = {
        'hairId': layer == 'hair' ? (isEquipped ? null : cosmeticId) : _avatar?['equipped_hair_id'],
        'topId': layer == 'outfit_top' ? (isEquipped ? null : cosmeticId) : _avatar?['equipped_top_id'],
        'bottomId': layer == 'outfit_bottom' ? (isEquipped ? null : cosmeticId) : _avatar?['equipped_bottom_id'],
        'accessoryId': layer == 'accessory' ? (isEquipped ? null : cosmeticId) : _avatar?['equipped_accessory_id'],
      };
      final updated = await api.equipAvatar(body);
      if (mounted) setState(() => _avatar = updated);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Equip failed: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _buy(Map<String, dynamic> cosmetic) async {
    final price = (cosmetic['unlock_price_gems'] as num?)?.toInt() ?? 0;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Confirm purchase'),
        content: Text('Buy "${cosmetic['title_en']}" for $price 💎?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Buy')),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _saving = true);
    try {
      final api = AdventureApi(context.read<ApiClient>());
      await api.buyCosmetic(cosmetic['id']);
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Purchased! -$price 💎')),
      );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Buy failed: $e')),
      );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_avatar == null) {
      return const Scaffold(body: Center(child: DbSkeletonBox(width: 24, height: 24, radius: DbRadius.sm)));
    }

    final owned = _ownedIds();
    final equipped = _equippedFor(_tab);
    final layerItems = _cosmetics.where((c) => c['layer_type'] == _tab).toList();
    final equippedSummary = _layerLabels.entries
        .map((e) {
          final id = _equippedFor(e.key);
          if (id == null) return null;
          final cos = _cosmetics.firstWhere(
            (c) => c['id'] == id,
            orElse: () => <String, dynamic>{},
          );
          return cos.isEmpty ? null : '${e.value}: ${cos['title_en']}';
        })
        .where((x) => x != null)
        .join(' · ');

    return Scaffold(
      appBar: AppBar(
        title: const Text('🎨 Customize'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFE2ECF5),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text('💎 $_gems',
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF2F7BB0),
                      fontSize: 14,
                    )),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Preview
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFF5E5C5), Color(0xFFF0D7A8)],
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              children: [
                Text(
                  _avatar!['base_code'] == 'girl' ? '👧' : '👦',
                  style: const TextStyle(fontSize: 96),
                ),
                const SizedBox(height: 8),
                Text(
                  _avatar!['base_code'] == 'girl' ? 'Girl' : 'Boy',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Color(0xFF6B4A1A),
                  ),
                ),
                if (equippedSummary.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    equippedSummary,
                    style: const TextStyle(fontSize: 11, color: Color(0xFF7A5A28)),
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Layer tabs
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _layerLabels.entries.map((e) {
                final active = _tab == e.key;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ElevatedButton(
                    onPressed: () => setState(() => _tab = e.key),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: active ? const Color(0xFF1F544B) : Colors.white,
                      foregroundColor: active ? Colors.white : Colors.black87,
                      side: BorderSide(color: active ? const Color(0xFF1F544B) : const Color(0xFFDDE4DF), width: 2),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text(e.value, style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),

          // Cosmetics grid
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: layerItems.length + 1,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 0.75,
            ),
            itemBuilder: (_, i) {
              // Index 0 = "None" option
              if (i == 0) {
                final active = equipped == null;
                return InkWell(
                  onTap: _saving || equipped == null ? null : () => _equip(_tab, equipped),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: active ? const Color(0xFFDCEBE5) : Colors.white,
                      border: Border.all(
                        color: active ? const Color(0xFF2B6E63) : const Color(0xFFDDE4DF),
                        width: 2,
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('🚫', style: TextStyle(fontSize: 40)),
                        SizedBox(height: 8),
                        Text('None',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                      ],
                    ),
                  ),
                );
              }

              final c = layerItems[i - 1];
              final isOwned = owned.contains(c['id']) ||
                  c['is_default'] == 1 ||
                  (c['unlock_price_gems'] as num?)?.toInt() == 0;
              final isEquipped = equipped == c['id'];
              final price = (c['unlock_price_gems'] as num?)?.toInt() ?? 0;
              final canAfford = _gems >= price;

              return Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isEquipped ? const Color(0xFFDCEBE5) : Colors.white,
                  border: Border.all(
                    color: isEquipped ? const Color(0xFF2B6E63) : const Color(0xFFDDE4DF),
                    width: 2,
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    const Text('🎨', style: TextStyle(fontSize: 36)),
                    const SizedBox(height: 6),
                    Expanded(
                      child: Text(
                        c['title_en'] ?? '',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                          color: Colors.black87,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (isOwned)
                      SizedBox(
                        width: double.infinity,
                        height: 30,
                        child: ElevatedButton(
                          onPressed: _saving ? null : () => _equip(_tab, c['id']),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isEquipped
                                ? const Color(0xFF1F544B)
                                : const Color(0xFFF4F4F5),
                            foregroundColor: isEquipped ? Colors.white : Colors.black87,
                            padding: EdgeInsets.zero,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          child: Text(
                            isEquipped ? '✓' : 'Equip',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                          ),
                        ),
                      )
                    else
                      SizedBox(
                        width: double.infinity,
                        height: 30,
                        child: ElevatedButton(
                          onPressed: (!canAfford || _saving) ? null : () => _buy(c),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0284C7),
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.zero,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          child: Text('💎 $price',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
