import 'package:flutter/material.dart';
import 'package:daybook_app/theme/tokens.dart';
import 'package:daybook_app/widgets/db/db_skeleton.dart';
import 'package:provider/provider.dart';
import '../../../core/api/api_client.dart';
import '../services/adventure_api.dart';

class PassportScreen extends StatefulWidget {
  const PassportScreen({super.key});
  @override
  State<PassportScreen> createState() => _PassportScreenState();
}

class _PassportScreenState extends State<PassportScreen> {
  List<Map<String, dynamic>>? _rows;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final api = AdventureApi(context.read<ApiClient>());
    final rows = await api.getPassport();
    if (mounted) setState(() => _rows = rows);
  }

  @override
  Widget build(BuildContext context) {
    if (_rows == null) {
      return const Scaffold(body: Center(child: const DbSkeletonBox(width: 24, height: 24, radius: DbRadius.sm)));
    }
    final unlocked = _rows!.where((r) => r['unlocked'] == true).length;

    return Scaffold(
      appBar: AppBar(title: const Text('🗺 Passport')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$unlocked / ${_rows!.length} locations discovered',
                style: const TextStyle(color: Colors.grey, fontSize: 14)),
            const SizedBox(height: 20),
            Expanded(
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.95,
                ),
                itemCount: _rows!.length,
                itemBuilder: (_, i) {
                  final r = _rows![i];
                  final isUnlocked = r['unlocked'] == true;
                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isUnlocked ? const Color(0xFFF5E5C5) : const Color(0xFFF1F4F0),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isUnlocked ? const Color(0xFFC68014) : const Color(0xFFDDE4DF),
                        width: 2,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(isUnlocked ? '🏛' : '🔒', style: const TextStyle(fontSize: 40)),
                        const SizedBox(height: 8),
                        Text(r['title_en'] ?? '',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        if (r['title_ar'] != null)
                          Text(r['title_ar'], style: const TextStyle(fontSize: 12, color: Colors.grey)),
                        const Spacer(),
                        if (isUnlocked && r['fact_text_en'] != null)
                          Text(r['fact_text_en'],
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 10, color: Colors.grey)),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
