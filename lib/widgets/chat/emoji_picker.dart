import '../brand/erydu_icons.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../db/db.dart';
import '../../core/i18n/l10n.dart';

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
    final c = DbColors.of(context);
    final visible = _visible;

    return SafeArea(
      child: SizedBox(
        height: 380,
        child: Column(
          children: [
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: DbSpace.x4),
                children: _categories.keys.map((k) {
                  final active = k == _tab && _query.isEmpty;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Material(
                      color: active ? c.primary : c.surfaceAlt,
                      borderRadius: DbRadius.rPill,
                      child: InkWell(
                        borderRadius: DbRadius.rPill,
                        onTap: () => setState(() {
                          _tab = k;
                          _query = '';
                        }),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: DbSpace.x3, vertical: 8),
                          child: Text(
                            k,
                            style: DbType.caption.copyWith(
                              color: active ? Colors.white : c.textMuted,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: DbSpace.x3),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: DbSpace.x4),
              child: Container(
                decoration: BoxDecoration(
                  color: c.surfaceAlt,
                  borderRadius: DbRadius.rMd,
                  border: Border.all(color: c.border),
                ),
                child: TextField(
                  onChanged: (v) => setState(() => _query = v),
                  style: DbType.body.copyWith(color: c.text),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: context.t('auto.search_emoji'),
                    hintStyle: DbType.body.copyWith(color: c.textFaint),
                    prefixIcon:
                        Icon(LucideIcons.search, size: 18, color: c.textMuted),
                    border: InputBorder.none,
                    contentPadding:
                        const EdgeInsets.symmetric(vertical: DbSpace.x2 + 2),
                  ),
                ),
              ),
            ),
            const SizedBox(height: DbSpace.x2),
            Expanded(
              child: visible.isEmpty
                  ? Center(
                      child: Text(context.t('chat.noEmoji'),
                          style: DbType.body.copyWith(color: c.textMuted)))
                  : GridView.builder(
                      padding: const EdgeInsets.all(DbSpace.x2),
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
                          onTap: () => widget.onPick?.call(e),
                          borderRadius: DbRadius.rSm,
                          child: Container(
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              borderRadius: DbRadius.rSm,
                              color: c.surfaceAlt,
                            ),
                            child: Center(child: EryduEmoji(e, size: 29)),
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
