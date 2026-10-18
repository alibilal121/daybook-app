import '../../../core/i18n/system_labels.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter/material.dart';

import '../../../core/i18n/l10n.dart';
import '../world/adventure_audio.dart';
import '../world/tracks.dart';

Future<void> showSoundPickerSheet(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF0A0818),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => const _SoundPickerSheet(),
  );
}

class _SoundPickerSheet extends StatefulWidget {
  const _SoundPickerSheet();
  @override
  State<_SoundPickerSheet> createState() => _SoundPickerSheetState();
}

class _SoundPickerSheetState extends State<_SoundPickerSheet> {
  late String _activeId;
  late String _category;
  bool _soundOn = true;

  static const _gold = Color(0xFFE8C87A);
  static const _goldLit = Color(0xFFF7E3B0);
  static const _goldDim = Color(0xFFB8862F);
  static const _edge = Color(0x33E8C87A);
  static const _edgeLit = Color(0xE6E8C87A);

  @override
  void initState() {
    super.initState();
    _activeId = kDefaultTrackId;
    _category = 'study';
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final id = await readStoredTrack();
    final cat = await readStoredCategory();
    final t = trackById(id);
    if (mounted) {
      setState(() {
        _activeId = id;
        _category = t.category != cat ? t.category : cat;
      });
    }
  }

  void _pickCategory(String id) {
    storeCategory(id);
    final list = tracksInCategory(id);
    if (list.isEmpty) return;
    storeTrack(list.first.id);
    setState(() {
      _category = id;
      _activeId = list.first.id;
    });
    AdventureAudio.instance.play(list.first.id);
  }

  void _pickTrack(String id) {
    storeTrack(id);
    setState(() => _activeId = id);
    AdventureAudio.instance.play(id);
  }

  void _toggleSound() {
    setState(() => _soundOn = !_soundOn);
    AdventureAudio.instance.setMuted(!_soundOn);
  }

  @override
  Widget build(BuildContext context) {
    final tracks = tracksInCategory(_category);
    final active = trackById(_activeId);
    final isPiano = _category == 'piano';
    final maxH = MediaQuery.of(context).size.height * 0.72;

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxH),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Handle
              Center(
                child: Container(
                  width: 40, height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    color: _gold.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // Label
              Text(context.t('adv.sound').toUpperCase(),
                  style: const TextStyle(
                    fontSize: 11, letterSpacing: 2,
                    color: Color(0x66F0E4C8),
                    fontWeight: FontWeight.w700,
                  )),

              const SizedBox(height: 10),

              // Sound on/off strip
              _toggleStrip(),

              const SizedBox(height: 12),

              // Category tabs
              _categoryRow(),

              const SizedBox(height: 12),

              // Now playing
              _nowPlaying(active),

              const SizedBox(height: 12),

              // Track list
              Flexible(
                child: _trackGrid(tracks, isPiano),
              ),

              const SizedBox(height: 8),
              Text(
                isPiano
                    ? context.t('ui.tracks_scroll_to_browse', {'v0': (tracks.length).toString()})
                    : context.t('auto.music_by_kevin_macleod_cc_by_4_0'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 10, color: Color(0x66F0E4C8),
                  letterSpacing: 0.6,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _toggleStrip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: _gold.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _edge),
      ),
      child: Row(
        children: [
          Text(context.t('ui.sound', {'v0': (context.t(_soundOn ? 'ui.soundOn' : 'ui.soundOff')).toString()}),
              style: const TextStyle(
                fontSize: 10.5, letterSpacing: 1.4,
                color: _goldDim, fontWeight: FontWeight.w700,
              )),
          const Spacer(),
          GestureDetector(
            onTap: _toggleSound,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: _soundOn ? _goldDim : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: _goldDim.withValues(alpha: 0.45)),
              ),
              child: Text(_soundOn ? context.t('auto.on') : context.t('auto.off'),
                  style: TextStyle(
                    fontSize: 10.5, fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                    color: _soundOn ? Colors.white : _goldDim,
                  )),
            ),
          ),
        ],
      ),
    );
  }

  Widget _categoryRow() {
    return Row(
      children: kCategories.map((c) {
        final on = c.id == _category;
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: GestureDetector(
              onTap: () => _pickCategory(c.id),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  gradient: on
                      ? const LinearGradient(colors: [
                          Color(0x3DE8C87A),
                          Color(0x33C4765A),
                        ])
                      : null,
                  color: on ? null : const Color(0x8C0C0E1E),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: on ? _edgeLit : _edge, width: 1.5),
                  boxShadow: on
                      ? [const BoxShadow(color: Color(0x33E8C87A), blurRadius: 16)]
                      : null,
                ),
                alignment: Alignment.center,
                child: Text(uiSystemLabel(context, c.label),
                    style: TextStyle(
                      fontSize: 11, fontWeight: FontWeight.w700,
                      color: on ? _goldLit : const Color(0xB3F0E4C8),
                    )),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _nowPlaying(Track t) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: _gold.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _edge),
      ),
      child: Row(
        children: [
          const Icon(LucideIcons.audioLines, size: 14, color: _goldLit),
          const SizedBox(width: 10),
          Expanded(
            child: Text(uiSystemLabel(context, t.label),
                maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _goldLit, fontSize: 12, fontWeight: FontWeight.w600,
                )),
          ),
          Text(uiSystemLabel(context, t.category).toUpperCase(),
              style: const TextStyle(
                color: Color(0x73F0E4C8), fontSize: 10, letterSpacing: 1.2,
              )),
        ],
      ),
    );
  }

  Widget _trackGrid(List<Track> tracks, bool scrollable) {
    return SingleChildScrollView(
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: tracks.map((t) {
          final on = t.id == _activeId;
          return SizedBox(
            width: (MediaQuery.of(context).size.width - 44) / 2,
            child: GestureDetector(
              onTap: () => _pickTrack(t.id),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                decoration: BoxDecoration(
                  color: on
                      ? _gold.withValues(alpha: 0.16)
                      : const Color(0x730C0E1E),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: on ? _edgeLit : _edge.withValues(alpha: 0.55),
                  ),
                ),
                child: Row(
                  children: [
                    Text(on ? '\u25B6' : '\u266A',
                        style: TextStyle(
                          fontSize: 11,
                          color: on ? _goldLit : const Color(0x73F0E4C8),
                        )),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(uiSystemLabel(context, t.label),
                          maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: on ? FontWeight.w700 : FontWeight.w500,
                            color: on ? _goldLit : const Color(0xB8F0E4C8),
                          )),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
