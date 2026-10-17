import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import 'file_viewer.dart' show PositionCallback;
import 'library_text.dart';

/// Audiobook chapter: recordings (streamed from archive.org) played one after another.
/// Position = {track, time}; progress = share of recordings played. Same shape as the web player.
class AudioPane extends StatefulWidget {
  const AudioPane({super.key, required this.tracks, required this.lang, required this.onPosition, this.saved, this.creditUrl});
  final List<Map<String, dynamic>> tracks;
  final String lang;
  final Map<String, dynamic>? saved;
  final String? creditUrl;
  final PositionCallback onPosition;
  @override
  State<AudioPane> createState() => _AudioPaneState();
}

class _AudioPaneState extends State<AudioPane> {
  static const _speeds = [0.75, 1.0, 1.25, 1.5, 2.0];
  final _player = AudioPlayer();
  int _idx = 0;
  double _speed = 1;
  Duration _pos = Duration.zero;
  Duration _dur = Duration.zero;
  bool _playing = false;
  bool _failed = false;
  final _subs = <StreamSubscription<dynamic>>[];
  int _lastSent = -1;

  @override
  void initState() {
    super.initState();
    final s = widget.saved;
    final t = s?['track'];
    _idx = (t is num ? t.toInt() : 0).clamp(0, widget.tracks.length - 1);
    final at = s?['time'];
    _subs.add(_player.positionStream.listen((p) {
      if (!mounted) return;
      setState(() => _pos = p);
      if (p.inSeconds != _lastSent && p.inSeconds % 3 == 0) {
        _lastSent = p.inSeconds;
        _report();
      }
    }));
    _subs.add(_player.durationStream.listen((d) {
      if (mounted) setState(() => _dur = d ?? Duration.zero);
    }));
    _subs.add(_player.playerStateStream.listen((st) {
      if (!mounted) return;
      setState(() => _playing = st.playing);
      if (st.processingState == ProcessingState.completed) _next(auto: true);
    }));
    _load(_idx, start: Duration(seconds: at is num ? at.toInt() : 0));
  }

  Future<void> _load(int i, {Duration start = Duration.zero}) async {
    try {
      setState(() { _idx = i; _failed = false; _pos = start; _dur = Duration.zero; });
      await _player.setUrl('${widget.tracks[i]['url']}', initialPosition: start == Duration.zero ? null : start);
      await _player.setSpeed(_speed);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  void _report() {
    final d = _dur.inSeconds;
    final frac = d > 0 ? (_pos.inSeconds / d).clamp(0.0, 1.0) : 0.0;
    widget.onPosition({'track': _idx, 'time': _pos.inSeconds}, (((_idx + frac) / widget.tracks.length) * 100).round());
  }

  Future<void> _next({bool auto = false}) async {
    if (_idx >= widget.tracks.length - 1) {
      if (auto) widget.onPosition({'track': _idx, 'time': 0}, 100);
      return;
    }
    final n = _idx + 1;
    widget.onPosition({'track': n, 'time': 0}, ((n / widget.tracks.length) * 100).round());
    await _load(n);
    if (auto) _player.play();
  }

  @override
  void dispose() {
    _report();
    for (final s in _subs) {
      s.cancel();
    }
    _player.dispose();
    super.dispose();
  }

  String _clock(Duration d) {
    final s = d.inSeconds;
    final h = s ~/ 3600, m = (s % 3600) ~/ 60, x = (s % 60).toString().padLeft(2, '0');
    return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:$x' : '$m:$x';
  }

  @override
  Widget build(BuildContext context) {
    final t = LibText(widget.lang);
    final title = '${widget.tracks[_idx]['title']}';
    return ListView(padding: const EdgeInsets.all(20), children: [
      Row(children: [
        const Icon(LucideIcons.headphones, size: 28),
        const SizedBox(width: 12),
        Expanded(child: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
        Text('${_idx + 1} / ${widget.tracks.length}'),
      ]),
      Slider(
        value: _pos.inSeconds.toDouble().clamp(0, _dur.inSeconds > 0 ? _dur.inSeconds.toDouble() : 1),
        max: _dur.inSeconds > 0 ? _dur.inSeconds.toDouble() : 1,
        onChanged: (v) => _player.seek(Duration(seconds: v.toInt())),
      ),
      Directionality(
        textDirection: TextDirection.ltr,
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(_clock(_pos)), Text(_clock(_dur))]),
      ),
      Directionality(
        textDirection: TextDirection.ltr,
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          IconButton(tooltip: t.previous, onPressed: _idx > 0 ? () => _load(_idx - 1) : null, icon: const Icon(LucideIcons.skipBack)),
          IconButton(tooltip: t.back15, onPressed: () => _player.seek(Duration(seconds: (_pos.inSeconds - 15).clamp(0, 1 << 30))), icon: const Icon(LucideIcons.rotateCcw)),
          IconButton.filled(
            iconSize: 36,
            tooltip: _playing ? t.pause : t.play,
            onPressed: () { _playing ? _player.pause() : _player.play(); },
            icon: Icon(_playing ? LucideIcons.pause : LucideIcons.play),
          ),
          IconButton(tooltip: t.fwd30, onPressed: () => _player.seek(Duration(seconds: _pos.inSeconds + 30)), icon: const Icon(LucideIcons.skipForward)),
          IconButton(tooltip: t.next, onPressed: _idx < widget.tracks.length - 1 ? () => _load(_idx + 1) : null, icon: const Icon(LucideIcons.skipForward)),
        ]),
      ),
      Wrap(alignment: WrapAlignment.center, spacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
        Text(t.speed),
        for (final s in _speeds)
          ChoiceChip(label: Text('$s×'), selected: _speed == s, onSelected: (_) { setState(() => _speed = s); _player.setSpeed(s); }),
      ]),
      if (_failed) Padding(padding: const EdgeInsets.only(top: 12), child: Text(t.audioFail, style: const TextStyle(color: Colors.red))),
      const SizedBox(height: 12),
      Text(t.chaptersTitle, style: const TextStyle(fontWeight: FontWeight.w800)),
      for (var i = 0; i < widget.tracks.length; i++)
        ListTile(
          dense: true,
          selected: i == _idx,
          leading: Text('${i + 1}'),
          title: Text('${widget.tracks[i]['title']}', maxLines: 1, overflow: TextOverflow.ellipsis),
          trailing: Text(((widget.tracks[i]['seconds'] as num?) ?? 0) > 0 ? _clock(Duration(seconds: (widget.tracks[i]['seconds'] as num).toInt())) : ''),
          onTap: () => _load(i),
        ),
      const SizedBox(height: 12),
      Text(t.audioBy, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)),
    ]);
  }
}
