import 'package:flutter/material.dart';
import '../../gamekit/game_kit.dart';
import '../../../../../core/i18n/l10n.dart';
import '../../../../../theme/app_theme.dart';

class CategorizeGame extends StatefulWidget {
  const CategorizeGame({
    super.key, required this.payload, required this.rtl,
    required this.onAnswer, this.locked = false,
  });
  final Map<String, dynamic> payload;
  final bool rtl;
  final GameAnswerCallback onAnswer;
  final bool locked;
  @override
  State<CategorizeGame> createState() => _CategorizeGameState();
}

class _CategorizeGameState extends State<CategorizeGame> {
  late List<Map<String, dynamic>> _groups;
  late List<String> _bank;
  final Map<String, List<String>> _placed = {};
  String? _selected;
  GameResult? _result;

  @override
  void initState() {
    super.initState();
    _groups = ((widget.payload['groups'] as List?) ?? [])
        .whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    final all = <String>[];
    for (final g in _groups) {
      for (final item in (g['items'] as List? ?? [])) {
        all.add(item.toString());
      }
    }
    _bank = shuffleWithSeed(all, hashStr(all.join('|')));
  }

  void _pickBank(String item) {
    if (widget.locked || _result != null) return;
    setState(() => _selected = _selected == item ? null : item);
  }

  void _dropToGroup(String groupName) {
    if (widget.locked || _result != null || _selected == null) return;
    setState(() {
      _bank.remove(_selected);
      _placed.putIfAbsent(groupName, () => []).add(_selected!);
      _selected = null;
    });
  }

  void _removeFromGroup(String groupName, String item) {
    if (widget.locked || _result != null) return;
    setState(() {
      _placed[groupName]?.remove(item);
      _bank.add(item);
    });
  }

  void _check() {
    if (widget.locked || _result != null) return;
    var correct = 0;
    var total = 0;
    for (final g in _groups) {
      final name = (g['name'] ?? '').toString();
      final expected = ((g['items'] as List?) ?? []).map((e) => e.toString()).toSet();
      total += expected.length;
      final placed = _placed[name] ?? [];
      for (final item in placed) {
        if (expected.contains(item)) correct++;
      }
    }
    final r = GameResult(score: correct.toDouble(), max: total.toDouble());
    setState(() => _result = r);
    widget.onAnswer(isCorrect: correct == total, score: correct.toDouble(), answerJson: {});
  }

  void _retry() {
    setState(() {
      _bank = shuffleWithSeed(
        _groups.expand((g) => (g['items'] as List? ?? [])).map((e) => e.toString()).toList(),
        hashStr('retry'),
      );
      _placed.clear();
      _selected = null;
      _result = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final theme = themeForCategory('logic');
    final title = (widget.payload['title'] ?? '').toString();
    if (_groups.isEmpty) {
      return GameShell(icon: '🗂️', label: context.t('auto.group_sort'), title: '',
          theme: theme, child: Text(context.t('auto.no_groups_configured')));
    }

    return GameShell(
      icon: '🗂️', label: context.t('auto.group_sort'), title: title, theme: theme,
      result: _result,
      onRetry: widget.locked ? null : _retry,
      footer: _placed.values.any((l) => l.isNotEmpty) && _result == null
          ? Row(children: [
              Expanded(child: FilledButton(
                onPressed: _check,
                style: FilledButton.styleFrom(
                  backgroundColor: theme.band,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(context.t('lesson.check'), style: const TextStyle(fontWeight: FontWeight.w800)),
              )),
            ])
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(context.t('auto.tap_an_item_then_tap_a_group'),
              style: TextStyle(fontSize: 13, color: p.slate)),
          const SizedBox(height: 10),
          Container(
            constraints: const BoxConstraints(minHeight: 60),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: p.paper,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: p.line),
            ),
            child: Wrap(
              spacing: 6, runSpacing: 6,
              children: _bank.map((item) => GameTile(
                state: _selected == item ? TileState.sel : TileState.idle,
                theme: theme,
                onTap: () => _pickBank(item),
                child: Text(item),
              )).toList(),
            ),
          ),
          const SizedBox(height: 16),
          ..._groups.map((g) {
            final name = (g['name'] ?? '').toString();
            final items = _placed[name] ?? [];
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GestureDetector(
                onTap: () => _dropToGroup(name),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.soft,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _selected != null ? theme.accent : theme.accent.withValues(alpha: 0.3),
                      width: 2,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name,
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: theme.dark)),
                      const SizedBox(height: 8),
                      if (items.isEmpty)
                        Text(context.t('auto.tap_to_drop_here'),
                            style: TextStyle(fontSize: 12, color: p.slate, fontStyle: FontStyle.italic))
                      else
                        Wrap(
                          spacing: 6, runSpacing: 6,
                          children: items.map((item) => GameTile(
                            state: TileState.sel, theme: theme,
                            onTap: () => _removeFromGroup(name, item),
                            child: Text(item),
                          )).toList(),
                        ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
