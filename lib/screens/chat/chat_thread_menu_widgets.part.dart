part of 'chat_thread_screen.dart';

// ═══════════════════════════════════════════════════════════════════
//  Attach sheet option — tinted icon tile, matching the pattern used
//  for course cards and result cards elsewhere in the app.
// ═══════════════════════════════════════════════════════════════════
class _AttachOption extends StatelessWidget {
  const _AttachOption({
    required this.icon,
    required this.label,
    required this.palette,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final DbColors palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = palette;
    return DbCard(
      padding: const EdgeInsets.symmetric(vertical: DbSpace.x5),
      radius: 12,
      color: c.surfaceAlt,
      borderColor: c.border,
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: c.primary.withValues(alpha: 0.12),
              borderRadius: DbRadius.rMd,
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 22, color: c.primary),
          ),
          const SizedBox(height: DbSpace.x2),
          Text(label,
              style: DbType.body
                  .copyWith(color: c.text, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  Conversation menu row
// ═══════════════════════════════════════════════════════════════════
class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.label,
    required this.palette,
    required this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final DbColors palette;
  final VoidCallback onTap;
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
              horizontal: DbSpace.x5, vertical: DbSpace.x3 + 2),
          child: Row(
            children: [
              Icon(icon, size: 20, color: destructive ? c.danger : c.textMuted),
              const SizedBox(width: DbSpace.x4),
              Text(label,
                  style: DbType.bodyLg
                      .copyWith(color: fg, fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ),
    );
  }
}
