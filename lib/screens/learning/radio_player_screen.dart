import 'package:daybook_app/core/config/app_config.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:just_audio/just_audio.dart';
import 'package:provider/provider.dart';
import '../../core/api/extra_api.dart';
import '../../core/audio/sound_service.dart';
import '../../models/radio.dart';
import '../../providers/radio_provider.dart';
import '../../widgets/media/duo_image.dart';
import '../../core/i18n/l10n.dart';
import 'package:daybook_app/widgets/db/db.dart';

class RadioPlayerScreen extends StatefulWidget {
  final String episodeId;
  const RadioPlayerScreen({super.key, required this.episodeId});

  @override
  State<RadioPlayerScreen> createState() => _RadioPlayerScreenState();
}

class _RadioPlayerScreenState extends State<RadioPlayerScreen> {
  final _player = AudioPlayer();
  int _current = 0;
  bool _playing = false;
  bool _loadFailed = false;
  bool _finishing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadEpisode());
    _player.playerStateStream.listen((s) {
      if (mounted) setState(() => _playing = s.playing);
    });
  }

  Future<void> _loadEpisode({bool force = false}) async {
    if (mounted) setState(() => _loadFailed = false);
    final d = await context
        .read<RadioProvider>()
        .loadDetail(widget.episodeId, force: force);
    if (!mounted) return;
    if (d == null) {
      setState(() => _loadFailed = true);
      return;
    }
    setState(() {
      _current = d.lastLineIndex.clamp(0, d.lines.length - 1);
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _playCurrent(RadioDetail d) async {
    if (d.lines.isEmpty) return;
    final line = d.lines[_current];
    if (line.audioUrl == null || line.audioUrl!.isEmpty) {
      // No audio — simulate
      setState(() => _playing = true);
      await Future.delayed(const Duration(milliseconds: 1200));
      if (mounted) {
        setState(() => _playing = false);
        _next(d);
      }
      return;
    }
    try {
      final full = line.audioUrl!.startsWith('http')
          ? line.audioUrl!
          : '${AppConfig.apiOrigin}/api${line.audioUrl}';
      await _player.setUrl(full);
      await _player.play();
    } catch (e) {
      debugPrint('play: $e');
    }
  }

  void _next(RadioDetail d) {
    // If we just finished the last line, mark complete
    if (_current >= d.lines.length - 1) {
      try {
        context.read<ExtraApi>().radioComplete(widget.episodeId);
      } catch (_) {}
    }
    if (_current < d.lines.length - 1) {
      setState(() => _current++);
      context.read<RadioProvider>().saveProgress(
            widget.episodeId,
            _current,
          );
    } else {
      _finish(d);
    }
  }

  void _prev() {
    if (_current > 0) setState(() => _current--);
  }

  Future<void> _finish(RadioDetail d) async {
    if (_finishing) return;
    setState(() => _finishing = true);
    sfx('finish');
    final xp = await context.read<RadioProvider>().complete(widget.episodeId);
    if (!mounted) return;
    setState(() => _finishing = false);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(context.t('auto.episode_complete')),
        content: Text(
          xp > 0
              ? 'You earned $xp XP for finishing this episode.'
              : context.t('auto.you_already_completed_this_episode'),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
            child: Text(context.t('common.done')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: Consumer<RadioProvider>(
          builder: (context, rp, _) {
            final d = rp.detailFor(widget.episodeId);
            if (d == null) {
              if (_loadFailed) {
                return DbEmptyState(
                  icon: LucideIcons.wifiOff,
                  title: context.t('auto.couldnt_load_episode'),
                  body: context.t('auto.check_your_connection_and_try_again'),
                  actionLabel: context.t('common.retry'),
                  onAction: () => _loadEpisode(force: true),
                );
              }
              return const Padding(
                padding: EdgeInsets.all(DbSpace.x5),
                child: DbListSkeleton(rows: 4, showAvatar: false),
              );
            }
            if (d.lines.isEmpty) {
              return DbEmptyState(
                icon: LucideIcons.radio,
                title: context.t('auto.no_lines_in_this_episode'),
              );
            }

            final progress = (_current + 1) / d.lines.length;
            final line = d.lines[_current];

            return LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 900;
                return Column(
                  children: [
                    // Top bar
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                          DbSpace.x4, DbSpace.x3, DbSpace.x4, DbSpace.x3),
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: () => Navigator.pop(context),
                            icon: Icon(LucideIcons.x, color: c.text),
                            splashRadius: 22,
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: DbSpace.x2),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(5),
                                child: LinearProgressIndicator(
                                  value: progress,
                                  minHeight: 10,
                                  backgroundColor: c.surfaceAlt,
                                  valueColor: AlwaysStoppedAnimation(c.primary),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: DbSpace.x3),
                          Text(
                            '${_current + 1}/${d.lines.length}',
                            style: DbType.caption.copyWith(
                              color: c.textMuted,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Episode header
                    Padding(
                      padding: EdgeInsets.symmetric(
                          horizontal: wide ? DbSpace.x10 : DbSpace.x5),
                      child: Row(
                        children: [
                          DuoImage(
                            src: d.coverImageUrl,
                            width: 56,
                            height: 56,
                            radius: DbRadius.rMd,
                          ),
                          const SizedBox(width: DbSpace.x3),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  d.title,
                                  style: DbType.titleLg.copyWith(color: c.text),
                                ),
                                Text(
                                  d.description,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: DbType.caption
                                      .copyWith(color: c.textMuted),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: DbSpace.x4),

                    // Line display
                    Expanded(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.symmetric(
                          horizontal: wide ? DbSpace.x10 : DbSpace.x5,
                          vertical: DbSpace.x4,
                        ),
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 680),
                            child: Column(
                              children: [
                                // Big avatar + line
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(DbSpace.x6),
                                  decoration: BoxDecoration(
                                    color: c.primary.withValues(alpha: 0.08),
                                    borderRadius: DbRadius.rXxl,
                                    border: Border.all(
                                      color: c.primary.withValues(alpha: 0.3),
                                      width: 2,
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      if (line.speakerAvatar != null)
                                        Text(line.speakerAvatar!,
                                            style:
                                                const TextStyle(fontSize: 64)),
                                      if (line.speaker != null) ...[
                                        const SizedBox(height: DbSpace.x2),
                                        Text(
                                          line.speaker!.toUpperCase(),
                                          style: DbType.label
                                              .copyWith(color: c.primary),
                                        ),
                                      ],
                                      const SizedBox(height: DbSpace.x3),
                                      Text(
                                        line.text,
                                        textAlign: TextAlign.center,
                                        style: DbType.heading.copyWith(
                                          color: c.text,
                                          fontSize: 26,
                                          height: 1.35,
                                        ),
                                      ),
                                      if (line.translation != null) ...[
                                        const SizedBox(height: DbSpace.x3),
                                        Text(
                                          line.translation!,
                                          textAlign: TextAlign.center,
                                          style: DbType.bodyLg.copyWith(
                                            color: c.textMuted,
                                            fontStyle: FontStyle.italic,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),

                                const SizedBox(height: DbSpace.x5),

                                // Play button
                                GestureDetector(
                                  onTap: () => _playCurrent(d),
                                  child: Container(
                                    width: 96,
                                    height: 96,
                                    decoration: BoxDecoration(
                                      color: c.primary,
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color:
                                              c.primary.withValues(alpha: 0.35),
                                          blurRadius: 20,
                                          offset: const Offset(0, 8),
                                        ),
                                      ],
                                    ),
                                    child: Icon(
                                      _playing
                                          ? LucideIcons.volume2
                                          : LucideIcons.play,
                                      size: 48,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: DbSpace.x2 + 2),
                                Text(
                                  _playing
                                      ? context.t('auto.playing')
                                      : context.t('auto.tap_to_play'),
                                  style: DbType.caption
                                      .copyWith(color: c.textMuted),
                                ),

                                const SizedBox(height: DbSpace.x8),

                                // Lines list (transcript)
                                ...d.lines.asMap().entries.map((e) {
                                  final i = e.key;
                                  final l = e.value;
                                  final active = i == _current;
                                  final past = i < _current;
                                  return Padding(
                                    padding: const EdgeInsets.only(
                                        bottom: DbSpace.x2),
                                    child: GestureDetector(
                                      onTap: () => setState(() => _current = i),
                                      child: AnimatedContainer(
                                        duration: DbMotion.fast,
                                        padding: const EdgeInsets.all(
                                            DbSpace.x3 + 2),
                                        decoration: BoxDecoration(
                                          color: active
                                              ? c.primary.withValues(alpha: 0.1)
                                              : c.surface,
                                          borderRadius: DbRadius.rLg,
                                          border: Border.all(
                                            color:
                                                active ? c.primary : c.border,
                                            width: 2,
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            if (l.speakerAvatar != null)
                                              Padding(
                                                padding: const EdgeInsets.only(
                                                    right: DbSpace.x2 + 2),
                                                child: Text(l.speakerAvatar!,
                                                    style: const TextStyle(
                                                        fontSize: 20)),
                                              ),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  if (l.speaker != null)
                                                    Text(
                                                      l.speaker!,
                                                      style:
                                                          DbType.label.copyWith(
                                                        color: past
                                                            ? c.textFaint
                                                            : c.primary,
                                                        fontSize: 10,
                                                      ),
                                                    ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    l.text,
                                                    style:
                                                        DbType.bodyLg.copyWith(
                                                      color: past
                                                          ? c.textFaint
                                                          : c.text,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            if (past)
                                              Icon(LucideIcons.checkCircle,
                                                  color: c.success, size: 18),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Bottom controls
                    Container(
                      padding: EdgeInsets.fromLTRB(
                          wide ? DbSpace.x10 : DbSpace.x5,
                          DbSpace.x3,
                          wide ? DbSpace.x10 : DbSpace.x5,
                          DbSpace.x4),
                      decoration: BoxDecoration(
                        color: c.surface,
                        border: Border(top: BorderSide(color: c.border)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: DbButton(
                              label: context.t('auto.previous'),
                              onPressed: _current > 0 ? _prev : null,
                              variant: DbButtonVariant.secondary,
                              size: DbButtonSize.lg,
                              expand: true,
                            ),
                          ),
                          const SizedBox(width: DbSpace.x3),
                          Expanded(
                            flex: 2,
                            child: DbButton(
                              label: _current < d.lines.length - 1
                                  ? context.t('learn.next')
                                  : (_finishing
                                      ? context.t('auto.finishing')
                                      : context.t('learn.finish')),
                              onPressed: _finishing ? null : () => _next(d),
                              variant: DbButtonVariant.primary,
                              size: DbButtonSize.lg,
                              expand: true,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}
