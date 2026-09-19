import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/locale_provider.dart';
import '../providers/school_provider.dart';
import '../models/school_models.dart';
import '../widgets/renderers/renderer_registry.dart';

class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key});
  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  List<SchoolReviewItem>? _rows;
  bool _loading = true;

  // Session state
  List<SchoolItem>? _items;
  int _index = 0;
  Map<String, dynamic>? _feedback;
  DateTime _startedAt = DateTime.now();
  String? _activeSkill;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final lang = context.read<LocaleProvider>().locale.languageCode;
    try {
      final rows = await context.read<SchoolProvider>().loadReviewDue(lang);
      if (mounted) setState(() { _rows = rows; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _startSkill(String skillId) async {
    final lang = context.read<LocaleProvider>().locale.languageCode;
    final items = await context.read<SchoolProvider>().loadNextItems(skillId, lang, limit: 5);
    if (!mounted) return;
    if (items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No items available for this skill yet.')),
      );
      return;
    }
    setState(() {
      _activeSkill = skillId;
      _items = items;
      _index = 0;
      _feedback = null;
      _startedAt = DateTime.now();
    });
  }

  Future<void> _handleAnswer({
    required bool isCorrect, required double score,
    required Map<String, dynamic> answerJson, int? distractorIndex,
  }) async {
    final item = _items![_index];
    final duration = DateTime.now().difference(_startedAt).inMilliseconds;
    setState(() => _feedback = {'isCorrect': isCorrect, 'score': score});
    try {
      await context.read<SchoolProvider>().logAttempt({
        'item_id': item.id,
        'template_code': item.templateCode,
        'is_correct': isCorrect,
        'score': score,
        'answer_json': answerJson,
        'duration_ms': duration,
        'difficulty_at_time': item.difficulty,
      });
    } catch (_) {}
  }

  Future<void> _next() async {
    if (_index + 1 >= _items!.length) {
      setState(() { _items = null; _activeSkill = null; _feedback = null; });
      await _load();
      return;
    }
    setState(() { _index++; _feedback = null; _startedAt = DateTime.now(); });
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LocaleProvider>().locale.languageCode;
    final isRtl = lang == 'ar' || lang == 'ku';

    // ── Active session ──
    if (_items != null) {
      final item = _items![_index];
      final isLast = _index == _items!.length - 1;
      final pct = ((_index + (_feedback != null ? 1 : 0)) / _items!.length);

      return Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => setState(() { _items = null; _activeSkill = null; _feedback = null; }),
          ),
          title: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: pct, minHeight: 8,
              backgroundColor: const Color(0xFFE4E4E7),
              valueColor: const AlwaysStoppedAnimation(Color(0xFF7C3AED)),
            ),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Center(child: Text('${_index + 1} / ${_items!.length}',
                style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey))),
            ),
          ],
        ),
        body: Directionality(
          textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('📅 REVIEW',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF7C3AED), letterSpacing: 1.5)),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: const Color(0xFFE4E4E7)),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: buildRenderer(
                      templateCode: item.templateCode,
                      payload: item.payload,
                      lang: lang,
                      onAnswer: _handleAnswer,
                      locked: _feedback != null,
                    ),
                  ),
                ),
              ),
              if (_feedback != null)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _feedback!['isCorrect'] == true ? const Color(0xFFECFDF5) : const Color(0xFFFEF2F2),
                    border: Border(
                      top: BorderSide(
                        color: _feedback!['isCorrect'] == true ? const Color(0xFF10B981) : const Color(0xFFF43F5E),
                        width: 2,
                      ),
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _feedback!['isCorrect'] == true ? '✅ Correct!' : '❌ Not quite',
                            style: TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 16,
                              color: _feedback!['isCorrect'] == true ? const Color(0xFF047857) : const Color(0xFFBE123C),
                            ),
                          ),
                        ),
                        SizedBox(
                          height: 44,
                          child: ElevatedButton(
                            onPressed: _next,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _feedback!['isCorrect'] == true ? const Color(0xFF059669) : const Color(0xFFE11D48),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: Text(isLast ? 'Done' : 'Continue',
                              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    }

    // ── Due list ──
    return Scaffold(
      appBar: AppBar(title: const Text('📅 Review queue')),
      body: _loading
        ? const Center(child: CircularProgressIndicator())
        : _rows == null || _rows!.isEmpty
          ? const Center(child: Padding(
              padding: EdgeInsets.all(24),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text('🎉', style: TextStyle(fontSize: 48)), SizedBox(height: 12),
                Text('Nothing due right now', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                SizedBox(height: 8),
                Text('Master more skills and they\'ll start appearing here.', style: TextStyle(color: Colors.grey), textAlign: TextAlign.center),
              ]),
            ))
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: _rows!.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final r = _rows![i];
                return Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14),
                    side: BorderSide(color: Colors.grey.shade300)),
                  child: ListTile(
                    leading: const Icon(Icons.event_repeat, color: Color(0xFF7C3AED)),
                    title: Text(r.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text('${r.intervalDays}d interval · ${(r.masteryScore * 100).round()}% mastery'),
                    trailing: const Icon(Icons.play_arrow),
                    onTap: () => _startSkill(r.skillId),
                  ),
                );
              },
            ),
    );
  }
}
