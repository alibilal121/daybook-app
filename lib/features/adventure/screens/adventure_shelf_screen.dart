import '../../../widgets/brand/erydu_icons.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/api/api_client.dart';
import '../../../core/i18n/l10n.dart';
import '../../../providers/locale_provider.dart';
import '../../../widgets/db/db.dart';
import '../services/adventure_api.dart';
import '../widgets/sound_picker_sheet.dart';
import '../widgets/adventure_scaffold.dart';
import '../widgets/adventure_app_bar.dart';

/// Native port of React's AdventureShelf.jsx.
///
/// Vertical list of subjects. Tap one to expand it, revealing a
/// horizontal track of "gates" (lesson bubbles) with the rider standing
/// on the current gate. Passed/locked/current states match the web.
///
/// The inline arcade game (AnswerCannon etc.) is React Three Fiber and
/// can't be ported natively — gates that need a game open the WebView.
class AdventureShelfScreen extends StatefulWidget {
  const AdventureShelfScreen({super.key});

  @override
  State<AdventureShelfScreen> createState() => _AdventureShelfScreenState();
}

class _AdventureShelfScreenState extends State<AdventureShelfScreen> {
  List<Map<String, dynamic>>? _subjects;
  String? _error;
  String? _expandedId;
  final bool _soundOn = true;
  int _xp = 0;
  int _gems = 0;
  int _atlasPassed = 0;
  int _atlasTotal = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final api = AdventureApi(context.read<ApiClient>());
      final av = await api.myAvatar();
      final quests = await api.listQuests();
      final worldRes = await api.worldTree();
      final books = (worldRes['books'] as List?)?.cast<Map>() ?? const [];

      final passed = quests.where((q) => q['claimed'] == true).length;

      final subjects = <Map<String, dynamic>>[];
      for (final b in books) {
        final bookMap = Map<String, dynamic>.from(b);
        final bookId = bookMap['id']?.toString();
        if (bookId == null) continue;

        // Fetch gates per book — safe to fail.
        List<Map<String, dynamic>> gates = const [];
        try {
          final gRes = await api.getGates(bookId);
          gates = gRes;
        } catch (_) {}

        final total = gates.length;
        final passedGates = gates.where((g) => g['passed'] == true).length;
        final percent = total == 0 ? 0.0 : passedGates / total;

        // Count units by distinct unit_id (if gates include it)
        final unitIds = <String>{};
        for (final g in gates) {
          final uid = g['unit_id']?.toString();
          if (uid != null) unitIds.add(uid);
        }

        subjects.add({
          'id': bookId,
          'title_en': bookMap['title_en'] ?? bookMap['subject_name_en'] ?? '',
          'title_ar': bookMap['title_ar'] ?? bookMap['subject_name_ar'] ?? '',
          'color':
              bookMap['accent_color'] ?? bookMap['subject_color'] ?? '#2B6E63',
          'percent': percent,
          'passed': passedGates,
          'total': total,
          'units': unitIds.isEmpty ? 1 : unitIds.length,
          'gates': gates,
        });
      }

      if (!mounted) return;
      setState(() {
        _xp = (av?['xp'] as num?)?.toInt() ?? 0;
        _gems = (av?['gems'] as num?)?.toInt() ?? 0;
        _atlasPassed = passed;
        _atlasTotal = quests.length;
        _subjects = subjects;
        _error = null;
      });
    } catch (e) {
      debugPrint('shelf load: $e');
      if (!mounted) return;
      if (_subjects == null) {
        // First load failed — show a full error state with retry.
        setState(() => _error = e.toString());
      } else {
        // Refresh failed — keep showing the previously loaded subjects.
        final isAr = context.read<LocaleProvider>().locale.languageCode == 'ar';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isAr
                ? 'تعذر التحديث. يتم عرض بيانات محفوظة.'
                : context.t('auto.couldnt_refresh_showing_saved_data')),
          ),
        );
      }
    }
  }

  Future<void> _openGate(Map<String, dynamic> gate) async {
    if (gate['unlocked'] != true && gate['passed'] != true) return;
    final lessonId = gate['lesson_id']?.toString();
    if (lessonId == null) return;
    await Navigator.pushNamed(
      context,
      '/adventure/gate',
      arguments: {'lessonId': lessonId},
    );
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final isAr = context.watch<LocaleProvider>().locale.languageCode == 'ar';
    final subjects = _subjects;

    if (_error != null && subjects == null) {
      return AdventureScaffold(
        appBar: AdventureAppBar(
            title: Text(isAr ? 'الأطلس' : context.t('auto.the_atlas'))),
        body: DbEmptyState(
          icon: LucideIcons.wifiOff,
          title:
              isAr ? 'تعذر التحميل' : context.t('auto.couldnt_load_the_atlas'),
          body: _error,
          actionLabel: isAr ? 'حاول مجدداً' : context.t('common.retry'),
          onAction: () {
            setState(() => _error = null);
            _load();
          },
        ),
      );
    }

    if (subjects == null) {
      return AdventureScaffold(
        appBar: AdventureAppBar(
            title: Text(isAr ? 'الأطلس' : context.t('auto.the_atlas'))),
        body: const Padding(
          padding: EdgeInsets.all(DbSpace.x5),
          child: DbListSkeleton(rows: 4),
        ),
      );
    }

    return AdventureScaffold(
      body: SafeArea(
        child: Column(
          children: [
            _topStrip(c, isAr),
            Expanded(
              child: subjects.isEmpty
                  ? DbEmptyState(
                      icon: LucideIcons.bookOpen,
                      title: isAr ? 'لا توجد كتب' : context.t('home.noBooks'),
                      body: isAr
                          ? 'اختر صفّك أولاً.'
                          : context.t('auto.pick_your_grade_first_2'),
                      actionLabel:
                          isAr ? 'المدرسة' : context.t('auto.go_to_school'),
                      onAction: () => Navigator.pushNamed(context, '/school'),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(
                          DbSpace.x4, DbSpace.x2, DbSpace.x4, DbSpace.x8),
                      children: [
                        for (final s in subjects)
                          _SubjectRow(
                            subject: s,
                            isAr: isAr,
                            open: s['id'] == _expandedId,
                            onToggle: () => setState(() {
                              _expandedId = _expandedId == s['id']
                                  ? null
                                  : s['id'] as String;
                            }),
                            onGateTap: _openGate,
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _topStrip(DbColors c, bool isAr) {
    final pct = _atlasTotal == 0 ? 0.0 : _atlasPassed / _atlasTotal;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
          DbSpace.x4, DbSpace.x2, DbSpace.x4, DbSpace.x2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: DbCard(
                  glass: true,
                  padding: const EdgeInsets.symmetric(
                      horizontal: DbSpace.x4, vertical: DbSpace.x3),
                  child: Row(
                    children: [
                      _stat(c, context.t('adv.xp'), '$_xp'),
                      _rune(c),
                      _stat(
                          c, isAr ? 'جواهر' : context.t('adv.gems'), '$_gems'),
                      _rune(c),
                      _stat(c, isAr ? 'الأطلس' : context.t('adv.atlas'),
                          '$_atlasPassed/$_atlasTotal'),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: DbSpace.x2),
              _iconRound(c,
                  icon: _soundOn ? LucideIcons.volume2 : LucideIcons.volumeX,
                  onTap: () async {
                await showSoundPickerSheet(context);
                if (mounted) setState(() {});
              }),
              const SizedBox(width: DbSpace.x2),
              _iconRound(c,
                  icon: LucideIcons.x, onTap: () => Navigator.pop(context)),
            ],
          ),
          if (_atlasTotal > 0) ...[
            const SizedBox(height: DbSpace.x2),
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                value: pct,
                minHeight: 3,
                backgroundColor: c.warning.withValues(alpha: 0.15),
                valueColor: AlwaysStoppedAnimation(c.warning),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _stat(DbColors c, String label, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label.toUpperCase(),
              style: DbType.label.copyWith(
                color: c.warning,
                fontSize: 9,
                letterSpacing: 1.6,
                fontWeight: FontWeight.w700,
              )),
          const SizedBox(height: 2),
          Text(value,
              style: DbType.titleLg.copyWith(
                color: c.text,
                fontWeight: FontWeight.w700,
              )),
        ],
      ),
    );
  }

  Widget _rune(DbColors c) {
    return Container(
      width: 1,
      height: 24,
      color: c.border,
      margin: const EdgeInsets.symmetric(horizontal: DbSpace.x3),
    );
  }

  Widget _iconRound(DbColors c,
      {required IconData icon, required VoidCallback onTap}) {
    return Material(
      color: c.surface,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: c.border),
          ),
          child: Icon(icon, size: 20, color: c.textMuted),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  Subject row — expandable shelf
// ═══════════════════════════════════════════════════════════════════
class _SubjectRow extends StatelessWidget {
  const _SubjectRow({
    required this.subject,
    required this.isAr,
    required this.open,
    required this.onToggle,
    required this.onGateTap,
  });

  final Map<String, dynamic> subject;
  final bool isAr;
  final bool open;
  final VoidCallback onToggle;
  final void Function(Map<String, dynamic> gate) onGateTap;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final title = (isAr ? subject['title_ar'] : subject['title_en']) ??
        subject['title_en'] ??
        subject['title_ar'] ??
        '';
    final alt = (isAr ? subject['title_en'] : subject['title_ar']) ?? '';
    final pct = ((subject['percent'] as num?) ?? 0).toDouble().clamp(0.0, 1.0);
    final color = _hex(subject['color'] as String?) ?? c.primary;
    final passed = (subject['passed'] as num?)?.toInt() ?? 0;
    final total = (subject['total'] as num?)?.toInt() ?? 0;
    final units = (subject['units'] as num?)?.toInt() ?? 0;
    final gates =
        (subject['gates'] as List?)?.cast<Map<String, dynamic>>() ?? const [];

    return Padding(
      padding: const EdgeInsets.only(bottom: DbSpace.x3),
      child: DbCard(
        glass: true,
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header row
            InkWell(
              onTap: onToggle,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                    DbSpace.x4, DbSpace.x3, DbSpace.x4, DbSpace.x3),
                child: Row(
                  children: [
                    _cube(color, open ? 50 : 44, total == 0),
                    const SizedBox(width: DbSpace.x3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Flexible(
                                child: Text(title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: DbType.titleLg.copyWith(
                                      color: c.text,
                                      fontWeight: FontWeight.w700,
                                    )),
                              ),
                              if (alt.isNotEmpty) ...[
                                const SizedBox(width: 10),
                                Flexible(
                                  child: Text(alt,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: DbType.caption.copyWith(
                                        color: c.textMuted,
                                      )),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: DbSpace.x2),
                          Row(
                            children: [
                              Expanded(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(2),
                                  child: LinearProgressIndicator(
                                    value: pct,
                                    minHeight: 4,
                                    backgroundColor:
                                        c.warning.withValues(alpha: 0.15),
                                    valueColor: AlwaysStoppedAnimation(color),
                                  ),
                                ),
                              ),
                              const SizedBox(width: DbSpace.x2),
                              Text('$passed/$total',
                                  style: DbType.label.copyWith(
                                    color: c.warning,
                                    fontWeight: FontWeight.w800,
                                  )),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            total == 0
                                ? (isAr
                                    ? 'لا دروس بعد'
                                    : context.t('auto.no_lessons_yet'))
                                : '$units ${isAr ? "وحدات" : context.t('book.units')} · $total ${isAr ? "بوابة" : "gates"}',
                            style: DbType.label.copyWith(
                              color: c.textMuted,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      open ? LucideIcons.chevronUp : LucideIcons.chevronRight,
                      size: 18,
                      color: c.textMuted,
                    ),
                  ],
                ),
              ),
            ),

            // Expanded track
            if (open) ...[
              Divider(height: 1, color: c.border),
              SizedBox(
                height: 200,
                child: gates.isEmpty
                    ? Center(
                        child: Text(
                          isAr
                              ? 'لا توجد دروس منشورة في هذا الكتاب بعد.'
                              : context.t(
                                  'auto.no_published_lessons_in_this_book_yet'),
                          style: DbType.body.copyWith(color: c.textMuted),
                        ),
                      )
                    : ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.fromLTRB(
                            DbSpace.x5, 70, DbSpace.x5, DbSpace.x5),
                        itemCount: gates.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(width: DbSpace.x3),
                        itemBuilder: (context, i) {
                          final g = gates[i];
                          final offset = (i.isEven ? 8.0 : -8.0); // gentle bob
                          return Transform.translate(
                            offset: Offset(0, offset),
                            child: _GateBubble(
                              gate: g,
                              isAr: isAr,
                              onTap: () => onGateTap(g),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _cube(Color color, double size, bool dim) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(color, Colors.white, 0.35)!,
            color,
            Color.lerp(color, Colors.black, 0.35)!,
          ],
          stops: const [0.0, 0.5, 1.0],
        ),
        border: Border.all(
          color: Colors.black.withValues(alpha: 0.18),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: dim ? 0.1 : 0.3),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: dim
          ? Center(
              child: EryduSymbol(
                  icon: LucideIcons.lock,
                  size: size * 0.47,
                  color: Colors.white70),
            )
          : null,
    );
  }

  Color? _hex(String? h) {
    if (h == null || h.isEmpty) return null;
    var v = h.replaceFirst('#', '');
    if (v.length == 6) v = 'FF$v';
    final n = int.tryParse(v, radix: 16);
    return n == null ? null : Color(n);
  }
}

// ═══════════════════════════════════════════════════════════════════
//  Gate bubble
// ═══════════════════════════════════════════════════════════════════
class _GateBubble extends StatelessWidget {
  const _GateBubble({
    required this.gate,
    required this.isAr,
    required this.onTap,
  });

  final Map<String, dynamic> gate;
  final bool isAr;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final passed = gate['passed'] == true;
    final current = gate['current'] == true;
    final unlocked = gate['unlocked'] == true;
    final playable = passed || unlocked;
    final index = (gate['index'] as num?)?.toInt() ?? 1;
    final title = (isAr ? gate['title_ar'] : gate['title_en']) ??
        gate['title_en'] ??
        gate['title_ar'] ??
        '';

    // Colours
    late Color bg, fg, border;
    late BoxShadow? shadow;

    if (passed) {
      bg = c.warning;
      fg = Colors.white;
      border = c.warning;
      shadow = BoxShadow(
        color: c.warning.withValues(alpha: 0.4),
        blurRadius: 12,
        offset: const Offset(0, 4),
      );
    } else if (current) {
      bg = c.surface;
      fg = c.text;
      border = c.warning;
      shadow = BoxShadow(
        color: c.warning.withValues(alpha: 0.35),
        blurRadius: 22,
        offset: const Offset(0, 6),
        spreadRadius: 4,
      );
    } else if (unlocked) {
      bg = c.surface;
      fg = c.text;
      border = c.border;
      shadow = BoxShadow(
        color: Colors.black.withValues(alpha: 0.08),
        blurRadius: 8,
        offset: const Offset(0, 3),
      );
    } else {
      bg = c.surfaceAlt;
      fg = c.textFaint;
      border = c.border;
      shadow = null;
    }

    return GestureDetector(
      onTap: playable ? onTap : null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: bg,
              shape: BoxShape.circle,
              border: Border.all(
                color: border,
                width: current ? 3 : 1.5,
              ),
              boxShadow: shadow == null ? null : [shadow],
            ),
            alignment: Alignment.center,
            child: passed
                ? const EryduArt('check', size: 36, fallback: '✅')
                : !unlocked
                    ? const EryduArt('lock', size: 34, fallback: '🔒')
                    : Text('$index',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: fg,
                        )),
          ),
          // Pointer triangle
          CustomPaint(
            size: const Size(18, 10),
            painter: _TrianglePainter(
              fill: bg,
              border: border,
            ),
          ),
          const SizedBox(height: 4),
          SizedBox(
            width: 90,
            child: Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: DbType.label.copyWith(
                color: c.textMuted,
                fontSize: 10,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrianglePainter extends CustomPainter {
  _TrianglePainter({required this.fill, required this.border});
  final Color fill;
  final Color border;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(1, 0)
      ..lineTo(size.width / 2, size.height - 1)
      ..lineTo(size.width - 1, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = fill);
    canvas.drawPath(
      path,
      Paint()
        ..color = border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(covariant _TrianglePainter old) =>
      old.fill != fill || old.border != border;
}
