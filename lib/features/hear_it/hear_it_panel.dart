import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/api/api_client.dart';
import '../../core/i18n/l10n.dart';
import '../../widgets/db/db.dart';
import 'clip_models.dart';
import 'clip_player.dart';
import 'clips_api.dart';

/// Search results for one word/phrase as a player you step through: the
/// clip plays from the moment the word is said and stops at the end of the
/// sentence. Mirrors React components/clips/HearItPanel.jsx.
class HearItPanel extends StatefulWidget {
  const HearItPanel({super.key, required this.query, this.lang});
  final String query;
  final String? lang;

  @override
  State<HearItPanel> createState() => _HearItPanelState();
}

class _HearItPanelState extends State<HearItPanel> {
  static const _prefsTranslation = 'hear_it_show_translation';
  static const _prefsRomanization = 'hear_it_show_romanization';

  late final ClipsApi _api = ClipsApi(context.read<ApiClient>());
  final _player = ClipPlayerController();
  List<ClipHit> _items = [];
  int _total = 0;
  int? _nextOffset;
  int _i = 0;
  bool _loading = true;
  bool _failed = false;
  bool _slow = false;
  bool _showTranslation = true;
  bool _showRomanization = true;
  ({int id, List<String> before, List<String> after})? _context;

  String _tr(String key, String fallback) {
    final v = context.t(key);
    return v == key ? fallback : v;
  }

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (!mounted) return;
      setState(() {
        _showTranslation = p.getBool(_prefsTranslation) ?? true;
        _showRomanization = p.getBool(_prefsRomanization) ?? true;
      });
    });
    _search();
  }

  @override
  void didUpdateWidget(HearItPanel old) {
    super.didUpdateWidget(old);
    if (old.query != widget.query || old.lang != widget.lang) _search();
  }

  Future<void> _search() async {
    setState(() { _loading = true; _failed = false; _i = 0; _context = null; });
    try {
      final r = await _api.search(widget.query, widget.lang);
      if (!mounted) return;
      setState(() {
        _items = r.items;
        _total = r.total;
        _nextOffset = r.nextOffset;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() { _loading = false; _failed = true; });
    }
  }

  Future<void> _loadMore() async {
    final off = _nextOffset;
    if (off == null) return;
    _nextOffset = null;
    try {
      final r = await _api.search(widget.query, widget.lang, offset: off);
      if (mounted) setState(() { _items = [..._items, ...r.items]; _nextOffset = r.nextOffset; });
    } catch (_) {}
  }

  void _go(int delta) {
    final next = (_i + delta).clamp(0, _items.length - 1);
    if (next >= _items.length - 2) _loadMore();
    setState(() { _i = next; _context = null; });
  }

  Future<void> _toggleContext() async {
    final clip = _items[_i];
    if (_context?.id == clip.id) { setState(() => _context = null); return; }
    try {
      final ctx = await _api.context(clip.id);
      if (mounted) setState(() => _context = (id: clip.id, before: ctx.before, after: ctx.after));
    } catch (_) {}
  }

  Future<void> _savePref(String key, bool value) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(key, value);
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);

    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(DbSpace.x8),
        child: DbGridShimmer(items: 2, columns: 1, aspect: 16 / 9),
      );
    }
    if (_failed) {
      return DbEmptyState(
        icon: LucideIcons.wifiOff,
        title: _tr('hearIt.error', 'Could not load clips. Try again.'),
        actionLabel: context.t('common.retry'),
        onAction: _search,
      );
    }
    if (_items.isEmpty) {
      return DbEmptyState(
        icon: LucideIcons.clapperboard,
        title: '${_tr('hearIt.noResults', 'No clips yet for')} “${widget.query}”',
        body: _tr('hearIt.noResultsHint', 'We add new videos regularly — try another word.'),
      );
    }

    final clip = _items[_i];
    final rtl = rtlLangs.contains(clip.video.lang);

    Widget control(IconData icon, String? label, VoidCallback? onTap, {bool selected = false}) {
      return OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 18),
        label: Text(label ?? ''),
        style: OutlinedButton.styleFrom(
          foregroundColor: selected ? c.primary : c.text,
          backgroundColor: selected ? c.primary.withValues(alpha: 0.08) : c.surface,
          side: BorderSide(color: selected ? c.primary : c.border, width: 2),
          padding: EdgeInsets.symmetric(horizontal: label == null ? 10 : 14, vertical: 12),
          minimumSize: const Size(48, 44),
        ),
      );
    }

    Widget toggle(String label, IconData icon, bool on, VoidCallback onTap) => FilterChip(
          selected: on,
          onSelected: (_) => onTap(),
          avatar: Icon(icon, size: 14),
          label: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
          showCheckmark: false,
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipPlayer(
          video: clip.video,
          startMs: clip.startMs,
          endMs: clip.endMs,
          controller: _player,
          rate: _slow ? 0.75 : 1.0,
        ),
        const SizedBox(height: DbSpace.x3),
        Container(
          padding: const EdgeInsets.all(DbSpace.x3),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: DbRadius.rXl,
            border: Border.all(color: c.border, width: 2),
          ),
          child: Column(children: [
            Semantics(
              liveRegion: true,
              child: _HighlightedText(
                text: clip.text,
                ranges: clip.highlight,
                rtl: rtl,
                style: DbType.titleLg.copyWith(fontSize: 22, color: c.text, height: 1.5),
                highlight: const Color(0xFFFDE68A),
              ),
            ),
            if (_showRomanization && clip.romanization != null)
              Text(clip.romanization!, textAlign: TextAlign.center, style: DbType.body.copyWith(color: c.textMuted)),
            if (_showTranslation && clip.translation != null)
              Text(clip.translation!, textAlign: TextAlign.center, style: DbType.body.copyWith(color: c.primary, fontWeight: FontWeight.w700)),
            if (_context?.id == clip.id) ...[
              Divider(color: c.border),
              for (final l in _context!.before)
                Text(l, textDirection: rtl ? TextDirection.rtl : null, style: DbType.body.copyWith(color: c.textMuted)),
              Text(clip.text, textDirection: rtl ? TextDirection.rtl : null, style: DbType.body.copyWith(color: c.text, fontWeight: FontWeight.w700)),
              for (final l in _context!.after)
                Text(l, textDirection: rtl ? TextDirection.rtl : null, style: DbType.body.copyWith(color: c.textMuted)),
            ],
          ]),
        ),
        const SizedBox(height: DbSpace.x3),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: DbSpace.x2,
          runSpacing: DbSpace.x2,
          children: [
            Tooltip(message: _tr('hearIt.previous', 'Previous clip'), child: control(LucideIcons.skipBack, null, _i > 0 ? () => _go(-1) : null)),
            control(LucideIcons.rotateCcw, _tr('hearIt.replay', 'Replay'), _player.replay, selected: true),
            control(LucideIcons.turtle, '0.75×', () => setState(() => _slow = !_slow), selected: _slow),
            Tooltip(message: _tr('hearIt.next', 'Next clip'), child: control(LucideIcons.skipForward, null, _i < _items.length - 1 ? () => _go(1) : null)),
          ],
        ),
        const SizedBox(height: DbSpace.x2),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: DbSpace.x2,
          runSpacing: DbSpace.x1,
          children: [
            Text('${_i + 1} / $_total', style: DbType.label.copyWith(color: c.textMuted)),
            toggle(_tr('hearIt.translation', 'Translation'), LucideIcons.languages, _showTranslation, () {
              setState(() => _showTranslation = !_showTranslation);
              _savePref(_prefsTranslation, _showTranslation);
            }),
            toggle(_tr('hearIt.romanization', 'Pinyin / reading'), LucideIcons.captions, _showRomanization, () {
              setState(() => _showRomanization = !_showRomanization);
              _savePref(_prefsRomanization, _showRomanization);
            }),
            toggle(_tr('hearIt.context', 'More context'), LucideIcons.alignLeft, _context?.id == clip.id, _toggleContext),
          ],
        ),
        const SizedBox(height: DbSpace.x2),
        Text(
          [clip.video.title, clip.video.speaker, clip.video.accent].whereType<String>().where((s) => s.isNotEmpty).join(' · '),
          textAlign: TextAlign.center,
          style: DbType.label.copyWith(color: c.textMuted, fontSize: 11),
        ),
      ],
    );
  }
}

class _HighlightedText extends StatelessWidget {
  const _HighlightedText({
    required this.text,
    required this.ranges,
    required this.rtl,
    required this.style,
    required this.highlight,
  });

  final String text;
  final List<({int start, int end})> ranges;
  final bool rtl;
  final TextStyle style;
  final Color highlight;

  @override
  Widget build(BuildContext context) {
    final spans = <TextSpan>[];
    var at = 0;
    for (final r in ranges) {
      if (r.start < at || r.end > text.length) continue;
      if (r.start > at) spans.add(TextSpan(text: text.substring(at, r.start)));
      spans.add(TextSpan(text: text.substring(r.start, r.end), style: TextStyle(backgroundColor: highlight)));
      at = r.end;
    }
    if (at < text.length) spans.add(TextSpan(text: text.substring(at)));
    return Text.rich(
      TextSpan(style: style, children: spans),
      textAlign: TextAlign.center,
      textDirection: rtl ? TextDirection.rtl : null,
    );
  }
}
