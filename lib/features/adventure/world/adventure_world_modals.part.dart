part of 'adventure_world_screen.dart';

class _NoHeartsModal extends StatelessWidget {
  const _NoHeartsModal({
    required this.isAr,
    required this.palette,
    required this.minutes,
    required this.onRefresh,
    required this.onDismiss,
  });

  final bool isAr;
  final AdventurePalette palette;
  final int minutes;
  final Future<void> Function() onRefresh;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xE0080416),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 400),
        padding: const EdgeInsets.fromLTRB(36, 36, 36, 32),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xF514102A), Color(0xFA0A081A)],
          ),
          border: Border.all(color: const Color(0x8CE8C87A)),
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [
            BoxShadow(
              color: Color(0xBF000000),
              blurRadius: 80,
              offset: Offset(0, 30),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('\u{1F494}', style: TextStyle(fontSize: 64)),
            const SizedBox(height: 12),
            Text(
              isAr ? 'لا قلوب متبقية' : context.t('auto.out_of_hearts'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'serif',
                fontSize: 28,
                fontWeight: FontWeight.w600,
                color: palette.goldBright,
                letterSpacing: 0.6,
              ),
            ),
            const SizedBox(height: 8),
            Directionality(
              textDirection: TextDirection.rtl,
              child: Text(
                'لا يمكنك لعب بوابة جديدة الآن',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 16,
                  color: palette.parchment.withValues(alpha: 0.72),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              isAr
                  ? 'القلب التالي خلال $minutes دقيقة'
                  : context.t('ui.next_heart_in_minutes', {'v0': (minutes).toString()}),
              style: TextStyle(
                fontSize: 13.5,
                height: 1.6,
                color: palette.parchment.withValues(alpha: 0.72),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                GestureDetector(
                  onTap: () async {
                    await onRefresh();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 28, vertical: 12),
                    decoration: BoxDecoration(
                      border: Border.all(color: palette.goldBright),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      isAr ? 'تحديث' : context.t('auto.refresh'),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: palette.gold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                GestureDetector(
                  onTap: onDismiss,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 28, vertical: 12),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFD4A843), Color(0xFFC4765A)],
                      ),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      isAr ? 'حسنًا' : context.t('common.ok'),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0A0818),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LockedHintToast extends StatelessWidget {
  const _LockedHintToast({
    required this.en,
    required this.ar,
    required this.palette,
  });

  final String en;
  final String ar;
  final AdventurePalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 460, minWidth: 320),
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xF014102A),
        border: Border.all(color: const Color(0x8CE8C87A)),
        borderRadius: BorderRadius.circular(10),
        boxShadow: const [
          BoxShadow(
            color: Color(0x8C000000),
            blurRadius: 40,
            offset: Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '\u{1F512} $en',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFFF7E3B0),
              letterSpacing: 0.3,
            ),
          ),
          if (ar.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              ar,
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Cairo',
                fontSize: 15,
                color: Color(0xFFF7E3B0),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
