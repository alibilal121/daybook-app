import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

const _categories = <String, List<String>>{
  'Smileys': [
    '😀',
    '😃',
    '😄',
    '😁',
    '😆',
    '😅',
    '🤣',
    '😂',
    '🙂',
    '🙃',
    '😉',
    '😊',
    '😇',
    '🥰',
    '😍',
    '🤩',
    '😘',
    '😗',
    '😚',
    '😙',
    '🥲',
    '😋',
    '😛',
    '😜',
    '🤪',
    '😝',
    '🤑',
    '🤗',
    '🤭',
    '🤫',
    '🤔',
    '🤐',
    '🤨',
    '😐',
    '😑',
    '😶',
    '😏',
    '😒',
    '🙄',
    '😬',
    '🤥',
    '😌',
    '😔',
    '😪',
    '🤤',
    '😴',
    '😷',
    '🤒',
    '🤕',
    '🤢',
    '🤮',
    '🥵',
    '🥶',
    '😵',
    '🤯',
    '🤠',
    '🥳',
    '😎',
    '🤓',
    '🧐',
    '😕',
    '😟',
    '🙁',
    '😮',
    '😯',
    '😲',
    '😳',
    '🥺',
    '😦',
    '😧',
    '😨',
    '😰',
    '😥',
    '😢',
    '😭',
    '😱',
    '😖',
    '😣',
    '😞',
    '😓',
    '😩',
    '😫',
    '🥱',
    '😤',
    '😡',
    '😠',
    '🤬',
    '😈',
    '👿',
  ],
  'Gestures': [
    '👋',
    '🤚',
    '🖐',
    '✋',
    '🖖',
    '👌',
    '🤌',
    '🤏',
    '✌️',
    '🤞',
    '🤟',
    '🤘',
    '🤙',
    '👈',
    '👉',
    '👆',
    '🖕',
    '👇',
    '☝️',
    '👍',
    '👎',
    '✊',
    '👊',
    '🤛',
    '🤜',
    '👏',
    '🙌',
    '👐',
    '🤲',
    '🤝',
    '🙏',
    '💪',
  ],
  'Hearts': [
    '❤️',
    '🧡',
    '💛',
    '💚',
    '💙',
    '💜',
    '🖤',
    '🤍',
    '🤎',
    '💔',
    '❣️',
    '💕',
    '💞',
    '💓',
    '💗',
    '💖',
    '💘',
    '💝',
    '💟',
  ],
  'Objects': [
    '🔥',
    '✨',
    '🎉',
    '🎊',
    '🎈',
    '🎁',
    '🏆',
    '🥇',
    '⭐',
    '🌟',
    '💫',
    '⚡',
    '💥',
    '💯',
    '✅',
    '❌',
    '⚠️',
    '❗',
    '❓',
    '💬',
    '💭',
    '📌',
    '📎',
    '🎯',
    '🚀',
    '💡',
    '🔔',
    '🔒',
    '🔑',
    '📱',
    '💻',
    '⌨️',
  ],
  'Food': [
    '🍎',
    '🍊',
    '🍋',
    '🍌',
    '🍉',
    '🍇',
    '🍓',
    '🫐',
    '🍒',
    '🍑',
    '🥭',
    '🍍',
    '🥥',
    '🥝',
    '🍅',
    '🥑',
    '🥦',
    '🥕',
    '🌽',
    '🍞',
    '🥐',
    '🥖',
    '🍕',
    '🍔',
    '🍟',
    '🌮',
    '🌯',
    '🍜',
    '🍝',
    '🍣',
    '🍱',
    '🍚',
    '🍛',
    '🍦',
    '🍰',
    '🎂',
    '🍫',
    '🍬',
    '🍭',
    '☕',
    '🍵',
    '🍺',
    '🍻',
    '🥂',
    '🍷',
  ],
  'Activities': [
    '⚽',
    '🏀',
    '🏈',
    '⚾',
    '🎾',
    '🏐',
    '🏉',
    '🎱',
    '🏓',
    '🏸',
    '🥊',
    '🥋',
    '⛳',
    '🎣',
    '🎽',
    '🛹',
    '🛼',
    '🎿',
    '⛸',
    '🥌',
    '🎯',
    '🎮',
    '🕹',
    '🎲',
    '♟',
    '🎭',
    '🎨',
    '🎬',
    '🎤',
    '🎧',
    '🎼',
    '🎹',
    '🥁',
    '🎷',
    '🎺',
    '🎸',
    '🪕',
    '🎻',
  ],
};

class EmojiPickerSheet extends StatefulWidget {
  const EmojiPickerSheet({super.key, this.onPick});
  final void Function(String emoji)? onPick;

  @override
  State<EmojiPickerSheet> createState() => _EmojiPickerSheetState();
}

class _EmojiPickerSheetState extends State<EmojiPickerSheet> {
  String _tab = 'Smileys';
  String _query = '';

  List<String> get _visible {
    if (_query.trim().isEmpty) return _categories[_tab] ?? const [];
    final q = _query.trim();
    final all = _categories.values.expand((e) => e).toList();
    return all.where((e) => e.contains(q)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final visible = _visible;
    return SafeArea(
      child: SizedBox(
        height: 360,
        child: Column(
          children: [
            // Category tabs
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                children: _categories.keys.map((k) {
                  final active = k == _tab && _query.isEmpty;
                  return Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                    child: ChoiceChip(
                      label: Text(k),
                      selected: active,
                      onSelected: (_) => setState(() {
                        _tab = k;
                        _query = '';
                      }),
                    ),
                  );
                }).toList(),
              ),
            ),
            // Search
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: 'Search emoji…',
                  prefixIcon: const Icon(LucideIcons.search, size: 18),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            // Grid
            Expanded(
              child: visible.isEmpty
                  ? const Center(child: Text('No emoji'))
                  : GridView.builder(
                      padding: const EdgeInsets.all(8),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 8,
                        mainAxisSpacing: 4,
                        crossAxisSpacing: 4,
                      ),
                      itemCount: visible.length,
                      itemBuilder: (context, i) {
                        final e = visible[i];
                        return InkWell(
                          onTap: () {
                            widget.onPick?.call(e);
                          },
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              color: theme.colorScheme.surfaceContainerHighest
                                  .withValues(alpha: 0.4),
                            ),
                            child:
                                Text(e, style: const TextStyle(fontSize: 22)),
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
