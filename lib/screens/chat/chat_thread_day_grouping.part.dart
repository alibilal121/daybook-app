part of 'chat_thread_screen.dart';

// Extracted without changing widget or interaction behavior.
extension _ChatThreadDayGrouping on _ChatThreadScreenState {
  // ── Day grouping ─────────────────────────────────
  String _dayLabel(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(d.year, d.month, d.day);
    final diff = today.difference(target).inDays;
    if (diff == 0) return context.t('page.today');
    if (diff == 1) return context.t('auto.yesterday');
    if (diff < 7) {
      const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      return names[d.weekday - 1];
    }
    return '${d.day}/${d.month}/${d.year}';
  }

  /// Same sender, close together in time → one visual run.
  bool _sameRun(ChatMessage a, ChatMessage b) {
    return a.senderId == b.senderId &&
        b.createdAt.difference(a.createdAt) < _ChatThreadScreenState._groupGap;
  }
}
