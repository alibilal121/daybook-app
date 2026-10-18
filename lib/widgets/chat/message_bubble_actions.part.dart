part of 'message_bubble.dart';

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.label,
    required this.palette,
    required this.onTap,
    this.iconColor,
    this.iconFill = 0,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final DbColors palette;
  final VoidCallback onTap;
  final Color? iconColor;
  final int iconFill;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final c = palette;
    final fg = destructive ? c.danger : c.text;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: DbSpace.x5,
            vertical: DbSpace.x3 + 2,
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 20.0,
                color: destructive ? c.danger : (iconColor ?? c.textMuted),
              ),
              const SizedBox(width: DbSpace.x4),
              Expanded(
                  child: Text(
                label,
                style: DbType.bodyLg
                    .copyWith(color: fg, fontWeight: FontWeight.w500),
              )),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  Full-screen video playback for a video attachment. The controller is
//  created lazily on open (never while the bubble is just sitting in the
//  list) and torn down on close, so a long thread with several video
//  messages never holds more than one decoder alive at a time.
// ═══════════════════════════════════════════════════════════════════
class _VideoPlayerDialog extends StatefulWidget {
  const _VideoPlayerDialog({required this.url});
  final String url;

  @override
  State<_VideoPlayerDialog> createState() => _VideoPlayerDialogState();
}

class _VideoPlayerDialogState extends State<_VideoPlayerDialog> {
  VideoPlayerController? _controller;
  bool _ready = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    final controller = VideoPlayerController.networkUrl(Uri.parse(widget.url));
    _controller = controller;
    controller.initialize().then((_) {
      if (!mounted) return;
      setState(() => _ready = true);
      controller.play();
    }).catchError((_) {
      if (mounted) setState(() => _failed = true);
    });
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (_failed)
              const Icon(LucideIcons.videoOff, color: Colors.white54, size: 40)
            else if (!_ready || controller == null)
              const CircularProgressIndicator(color: Colors.white)
            else
              GestureDetector(
                onTap: () => setState(() {
                  controller.value.isPlaying
                      ? controller.pause()
                      : controller.play();
                }),
                child: AspectRatio(
                  aspectRatio: controller.value.aspectRatio,
                  child: Stack(
                    alignment: Alignment.bottomCenter,
                    children: [
                      VideoPlayer(controller),
                      VideoProgressIndicator(controller, allowScrubbing: true),
                    ],
                  ),
                ),
              ),
            PositionedDirectional(
              top: 4,
              end: 4,
              child: IconButton(
                icon: const Icon(LucideIcons.x, color: Colors.white),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectCircle extends StatelessWidget {
  const _SelectCircle({required this.selected, required this.palette});
  final bool selected;
  final DbColors palette;

  @override
  Widget build(BuildContext context) {
    final c = palette;
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? c.primary : Colors.transparent,
        border: Border.all(
          color: selected ? c.primary : c.borderStrong,
          width: 2,
        ),
      ),
      alignment: Alignment.center,
      child: selected
          ? const Icon(LucideIcons.check, size: 12, color: Colors.white)
          : null,
    );
  }
}
