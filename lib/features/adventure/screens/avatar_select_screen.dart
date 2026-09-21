import 'package:flutter/material.dart';
import 'package:daybook_app/theme/tokens.dart';
import 'package:daybook_app/widgets/db/db_skeleton.dart';
import 'package:provider/provider.dart';
import '../../../core/api/api_client.dart';
import '../services/adventure_api.dart';

class AvatarSelectScreen extends StatefulWidget {
  const AvatarSelectScreen({super.key});
  @override
  State<AvatarSelectScreen> createState() => _AvatarSelectScreenState();
}

class _AvatarSelectScreenState extends State<AvatarSelectScreen> {
  List<Map<String, dynamic>>? _bases;
  String? _selected;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final api = AdventureApi(context.read<ApiClient>());
    final b = await api.listBases();
    if (mounted) setState(() => _bases = b);
  }

  Future<void> _confirm() async {
    if (_selected == null) return;
    setState(() => _saving = true);
    try {
      final api = AdventureApi(context.read<ApiClient>());
      await api.selectBase(_selected!);
      if (mounted) Navigator.of(context).pushReplacementNamed('/adventure');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_bases == null) {
      return const Scaffold(body: Center(child: const DbSkeletonBox(width: 24, height: 24, radius: DbRadius.sm)));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('🧭 Choose your explorer')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Text(
              'Pick a boy or girl — you can customize your look later.',
              style: TextStyle(color: Colors.grey, fontSize: 14),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                children: _bases!.map((b) {
                  final isSelected = _selected == b['id'];
                  return InkWell(
                    onTap: () => setState(() => _selected = b['id'] as String),
                    borderRadius: BorderRadius.circular(24),
                    child: Container(
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFFDCEBE5) : Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: isSelected ? const Color(0xFF2B6E63) : const Color(0xFFDDE4DF),
                          width: 3,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            b['code'] == 'girl' ? '👧' : '👦',
                            style: const TextStyle(fontSize: 72),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            b['title_en'] ?? '',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          if (isSelected)
                            const Padding(
                              padding: EdgeInsets.only(top: 8),
                              child: Text('✓ Selected',
                                  style: TextStyle(color: Color(0xFF1F544B), fontWeight: FontWeight.bold)),
                            ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: (_selected == null || _saving) ? null : _confirm,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1F544B),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: Text(
                  _saving ? 'Saving…' : 'Start my journey →',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
