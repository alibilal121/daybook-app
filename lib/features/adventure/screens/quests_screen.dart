import 'package:flutter/material.dart';
import 'package:daybook_app/theme/tokens.dart';
import 'package:daybook_app/widgets/db/db_skeleton.dart';
import 'package:provider/provider.dart';
import '../../../core/api/api_client.dart';
import '../services/adventure_api.dart';

class QuestsScreen extends StatefulWidget {
  const QuestsScreen({super.key});
  @override
  State<QuestsScreen> createState() => _QuestsScreenState();
}

class _QuestsScreenState extends State<QuestsScreen> {
  List<Map<String, dynamic>>? _quests;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final api = AdventureApi(context.read<ApiClient>());
    final q = await api.listQuests();
    if (mounted) setState(() => _quests = q);
  }

  Future<void> _claim(String id) async {
    try {
      final api = AdventureApi(context.read<ApiClient>());
      final r = await api.claimQuest(id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('+${r['reward_xp']} XP · +${r['reward_gems']} 💎')),
      );
      _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Claim failed: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_quests == null) {
      return const Scaffold(body: Center(child: const DbSkeletonBox(width: 24, height: 24, radius: DbRadius.sm)));
    }
    final active = _quests!.where((q) => q['claimed'] != true).toList();
    final done = _quests!.where((q) => q['claimed'] == true).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('📜 Quest log')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (active.isNotEmpty) ...[
            const Text('ACTIVE',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1.5)),
            const SizedBox(height: 8),
            ...active.map(_buildQuest),
          ],
          if (done.isNotEmpty) ...[
            const SizedBox(height: 24),
            const Text('COMPLETED',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1.5)),
            const SizedBox(height: 8),
            ...done.map((q) => Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: Colors.grey.shade300),
                  ),
                  child: ListTile(
                    leading: const Text('✅', style: TextStyle(fontSize: 20)),
                    title: Text(q['title_en'] ?? ''),
                    trailing: const Text('claimed', style: TextStyle(fontSize: 11, color: Colors.grey)),
                  ),
                )),
          ],
        ],
      ),
    );
  }

  Widget _buildQuest(Map<String, dynamic> q) {
    final complete = q['complete'] == true;
    final progress = (q['progress'] as num?)?.toDouble() ?? 0;
    final target = (q['target'] as num?)?.toDouble() ?? 1;
    final pct = (target == 0) ? 0.0 : (progress / target).clamp(0, 1);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: complete ? const Color(0xFFF5E5C5) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: complete ? const Color(0xFFC68014) : const Color(0xFFDDE4DF),
            width: 2,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(complete ? '⭐' : '📜', style: const TextStyle(fontSize: 20)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(q['title_en'] ?? '',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                ),
                if (complete)
                  SizedBox(
                    height: 34,
                    child: ElevatedButton(
                      onPressed: () => _claim(q['id']),
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFC68014)),
                      child: const Text('Claim',
                          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: pct.toDouble(),
                minHeight: 8,
                backgroundColor: const Color(0xFFDDE4DF),
                valueColor: AlwaysStoppedAnimation(
                  complete ? const Color(0xFFC68014) : const Color(0xFF2B6E63),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text('${progress.toInt()} / ${target.toInt()}',
                style: const TextStyle(fontSize: 11, color: Colors.grey)),
            const SizedBox(height: 6),
            Row(
              children: [
                if ((q['reward_xp'] as num?) != null && (q['reward_xp'] as num) > 0)
                  Text('+${q['reward_xp']} XP  ', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                if ((q['reward_gems'] as num?) != null && (q['reward_gems'] as num) > 0)
                  Text('+${q['reward_gems']} 💎  ', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                if (q['reward_item_id'] != null) const Text('🏆 Item', style: TextStyle(fontSize: 11)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
