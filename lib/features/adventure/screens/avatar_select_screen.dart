import 'package:flutter/material.dart';
import 'package:daybook_app/widgets/db/db_skeleton.dart';
import 'package:provider/provider.dart';
import '../../../core/api/api_client.dart';
import '../../../core/i18n/l10n.dart';
import '../services/adventure_api.dart';
import '../widgets/adventure_scaffold.dart';
import '../widgets/adventure_app_bar.dart';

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
          SnackBar(content: Text(context.t('ui.failed'))),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_bases == null) {
      return AdventureScaffold(
        appBar: AdventureAppBar(title: Text(context.t('auto.choose_your_explorer'))),
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: DbShimmer(
            child: Column(
              children: [
                const DbSkeletonBox(width: 260, height: 14),
                const SizedBox(height: 8),
                const DbSkeletonBox(width: 160, height: 14),
                const SizedBox(height: 24),
                Expanded(
                  child: GridView.count(
                    crossAxisCount: 2,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    children: List.generate(
                      4,
                      (_) => const DbSkeletonBox(
                        height: double.infinity,
                        radius: 24,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const DbSkeletonBox(height: 52, radius: 16),
              ],
            ),
          ),
        ),
      );
    }

    return AdventureScaffold(
      appBar: AdventureAppBar(title: Text(context.t('auto.choose_your_explorer'))),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text(
              context.t('auto.pick_a_boy_or_girl_you_can_customize_your_look_later'),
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
                        color: isSelected
                            ? const Color(0x59E8C87A)
                            : (Theme.of(context).brightness ==
                                    Brightness.dark
                                ? const Color(0x8C0A081A)
                                : const Color(0x73FBF3DE)),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: isSelected
                              ? const Color(0xFFE8C87A)
                              : const Color(0x59B8862F),
                          width: 2.5,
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
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                '✓ ${context.t('game.selected')}',
                                style: TextStyle(
                                  color: Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? const Color(0xFFF2E8D2)
                                      : const Color(0xFF5A3A1E),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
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
                  _saving ? context.t('work.saving') : context.t('auto.start_my_journey'),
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
