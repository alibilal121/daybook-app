import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'library_text.dart';

/// Reading frame shared by every library reader: app bar with progress, optional contents button and
/// Study mode (a soft warm tint over the page, a study timer and an eye-rest reminder every 25 minutes).
class StudyShell extends StatefulWidget {
  const StudyShell({
    super.key,
    required this.title,
    required this.lang,
    required this.child,
    this.subtitle,
    this.pct = 0,
    this.onContents,
    this.bottom,
  });

  final String title;
  final String? subtitle;
  final String lang;
  final int pct;
  final Widget child;
  final VoidCallback? onContents;
  final Widget? bottom;

  @override
  State<StudyShell> createState() => _StudyShellState();
}

class _StudyShellState extends State<StudyShell> {
  // overlay opacity per level, warm paper tone
  static const _levels = [0.12, 0.2, 0.3];
  static const _breakEvery = 25 * 60;

  bool _study = false;
  int _level = 0;
  int _seconds = 0;
  int _rest = 0; // seconds left of the 20-second rest, 0 = none
  bool _breakAsked = false;
  Timer? _timer;
  SharedPreferences? _prefs;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (!mounted) return;
      setState(() {
        _prefs = p;
        _study = p.getBool('reader_study') ?? false;
        _level = (p.getInt('reader_level') ?? 0).clamp(0, 2);
      });
      if (_study) _startTimer();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        if (_rest > 0) {
          _rest--;
          return;
        }
        _seconds++;
        if (_seconds % _breakEvery == 0) _breakAsked = true;
      });
    });
  }

  void _toggle() {
    setState(() {
      _study = !_study;
      _breakAsked = false;
      _rest = 0;
    });
    _prefs?.setBool('reader_study', _study);
    if (_study) {
      _startTimer();
    } else {
      _timer?.cancel();
    }
  }

  String _mmss(int s) => '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final t = LibText(widget.lang);
    final bg = _study ? const Color(0xFFF4ECD8) : null;
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15)),
            if (widget.subtitle != null && widget.subtitle!.isNotEmpty)
              Text(widget.subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
          ],
        ),
        actions: [
          if (_study)
            Center(child: Padding(padding: const EdgeInsetsDirectional.only(end: 4), child: Text(_mmss(_seconds % 6000), style: const TextStyle(fontSize: 12)))),
          IconButton(
            tooltip: t.studyMode,
            icon: Icon(LucideIcons.eye, color: _study ? Colors.amber.shade800 : null),
            onPressed: _toggle,
          ),
          if (_study)
            PopupMenuButton<int>(
              tooltip: t.studyLevel,
              icon: const Icon(LucideIcons.sun),
              onSelected: (v) {
                setState(() => _level = v);
                _prefs?.setInt('reader_level', v);
              },
              itemBuilder: (_) => [for (var i = 0; i < 3; i++) CheckedPopupMenuItem(value: i, checked: _level == i, child: Text('${t.studyLevel} ${i + 1}'))],
            ),
          if (widget.onContents != null) IconButton(tooltip: t.contents, icon: const Icon(LucideIcons.list), onPressed: widget.onContents),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(3),
          child: LinearProgressIndicator(value: (widget.pct.clamp(0, 100)) / 100, minHeight: 3),
        ),
      ),
      body: Stack(
        children: [
          Column(children: [Expanded(child: widget.child), if (widget.bottom != null) widget.bottom!]),
          // soft warm light: tints everything under it and never takes touches
          if (_study)
            Positioned.fill(
              child: IgnorePointer(child: ColoredBox(color: const Color(0xFFFFA64D).withValues(alpha: _levels[_level]))),
            ),
          if (_study && _breakAsked && _rest == 0)
            Positioned(
              left: 16,
              right: 16,
              bottom: 24,
              child: Material(
                elevation: 6,
                borderRadius: BorderRadius.circular(16),
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(t.breakTitle, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Colors.black87)),
                    const SizedBox(height: 4),
                    Text(t.breakBody, style: const TextStyle(color: Colors.black54)),
                    const SizedBox(height: 12),
                    Row(children: [
                      FilledButton(onPressed: () => setState(() { _breakAsked = false; _rest = 20; }), child: Text(t.breakStart)),
                      const SizedBox(width: 8),
                      TextButton(onPressed: () => setState(() => _breakAsked = false), child: Text(t.breakKeep)),
                    ]),
                  ]),
                ),
              ),
            ),
          if (_rest > 0)
            Positioned.fill(
              child: ColoredBox(
                color: const Color(0xFF1C1917).withValues(alpha: 0.92),
                child: Center(child: Text('$_rest', style: const TextStyle(color: Colors.white, fontSize: 64, fontWeight: FontWeight.w800))),
              ),
            ),
        ],
      ),
    );
  }
}
