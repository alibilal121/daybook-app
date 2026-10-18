import '../../../widgets/brand/erydu_icons.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/api/api_client.dart';
import '../../../core/i18n/l10n.dart';
import '../../../providers/locale_provider.dart';
import '../../../widgets/db/db.dart';
import '../services/adventure_api.dart';
import '../world/broomrider/br_painter.dart';
import '../world/broomrider/br_variants.dart';

/// Native port of React's BookMap.jsx.
///
/// One book. Header with progress. One band per unit, each with a
/// horizontal track of gates. The rider sprite stands on the current
/// gate. Passed gates are green, current is amber + pulse, locked are
/// grey. A next-term door sits below when the book has one.
class BookMapScreen extends StatefulWidget {
  const BookMapScreen({super.key, required this.bookId});
  final String bookId;

  @override
  State<BookMapScreen> createState() => _BookMapScreenState();
}

class _BookMapScreenState extends State<BookMapScreen> {
  Map<String, dynamic>? _data;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final api = AdventureApi(context.read<ApiClient>());
      final data = await api.getBookTree(widget.bookId);
      if (!mounted) return;
      setState(() {
        _data = data;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  void _openGate(Map<String, dynamic> gate) {
    final lessonId = gate['lesson_id']?.toString();
    if (lessonId == null) return;
    // Arcade games are React Three Fiber — they run inside the WebView.
    Navigator.pushNamed(
      context,
      '/adventure/gate',
      arguments: {
        'lessonId': lessonId,
        'bookId': widget.bookId,
      },
    );
  }

  void _openNextTerm(String nextTermId) {
    Navigator.pushReplacementNamed(
      context,
      '/adventure/book',
      arguments: {'bookId': nextTermId},
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final isAr = context.watch<LocaleProvider>().locale.languageCode == 'ar';

    if (_loading) {
      return Scaffold(
        backgroundColor: c.bg,
        appBar: AppBar(title: Text(isAr ? 'الخريطة' : context.t('auto.map'))),
        body: const Padding(
          padding: EdgeInsets.all(DbSpace.x5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DbSkeletonBox(height: 60, radius: DbRadius.md),
              SizedBox(height: DbSpace.x3),
              DbCourseCardSkeleton(),
              SizedBox(height: DbSpace.x3),
              DbCourseCardSkeleton(),
            ],
          ),
        ),
      );
    }

    if (_error != null || _data == null) {
      return Scaffold(
        backgroundColor: c.bg,
        appBar: AppBar(title: Text(isAr ? 'الخريطة' : context.t('auto.map'))),
        body: DbEmptyState(
          icon: LucideIcons.wifiOff,
          title: isAr
              ? 'تعذر تحميل الكتاب'
              : context.t('auto.couldnt_load_this_book'),
          body: _error ?? '',
          actionLabel: isAr ? 'حاول مجدداً' : context.t('common.retry'),
          onAction: _load,
        ),
      );
    }

    final book = Map<String, dynamic>.from(_data!['book'] as Map? ?? {});
    final progress =
        Map<String, dynamic>.from(_data!['progress'] as Map? ?? {});
    final balance = Map<String, dynamic>.from(_data!['balance'] as Map? ?? {});
    final nextTerm = _data!['next_term'] as Map?;
    final currentGateId = _data!['currentGateId']?.toString();

    // Real server response: { units: [...], gates: [...] } — group gates by unit.
    final unitsRaw = (_data!['units'] as List?)?.cast<Map>() ?? const [];
    final gatesRaw = (_data!['gates'] as List?)?.cast<Map>() ?? const [];

    // Group gates by unit_id, preserving order.
    final gateGroups = <Map<String, dynamic>>[];
    if (unitsRaw.isEmpty && gatesRaw.isNotEmpty) {
      gateGroups.add({
        'unit': {'id': 'all', 'title_en': 'Lessons', 'title_ar': 'الدروس'},
        'gates': gatesRaw,
      });
    } else {
      for (final u in unitsRaw) {
        final unitMap = Map<String, dynamic>.from(u);
        final unitId = unitMap['id']?.toString();
        final gates = gatesRaw.where((g) {
          final m = Map<String, dynamic>.from(g);
          return m['unit_id']?.toString() == unitId;
        }).toList();
        if (gates.isEmpty) continue;
        gateGroups.add({'unit': unitMap, 'gates': gates});
      }
      // Any orphan gates (no matching unit) go into a fallback band
      final orphanGates = gatesRaw.where((g) {
        final m = Map<String, dynamic>.from(g);
        final uid = m['unit_id']?.toString();
        return uid == null ||
            !unitsRaw.any((u) {
              final um = Map<String, dynamic>.from(u);
              return um['id']?.toString() == uid;
            });
      }).toList();
      if (orphanGates.isNotEmpty) {
        gateGroups.add({
          'unit': {'id': 'other', 'title_en': 'Other', 'title_ar': 'أخرى'},
          'gates': orphanGates,
        });
      }
    }

    final pct = ((progress['percent'] as num?) ?? 0).toDouble().clamp(0.0, 1.0);
    final passed = (progress['passed'] as num?)?.toInt() ?? 0;
    final total = (progress['total'] as num?)?.toInt() ?? 0;

    final title = (isAr ? book['subject_name_ar'] : book['subject_name_en']) ??
        book['title_ar'] ??
        book['title_en'] ??
        '';
    final termLabel = isAr ? book['term_name_ar'] : book['term_name_en'];
    final accent = _hex(book['subject_color'] as String?) ?? c.primary;
    final isFocus = balance['is_target'] == true;

    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        title: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    termLabel == null
                        ? title.toString()
                        : '$title · $termLabel',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: DbType.title.copyWith(color: c.text),
                  ),
                  Text(
                    isAr
                        ? '$passed من $total · ${(pct * 100).round()}%'
                        : context.t('ui.passed', {'v0': (passed).toString(), 'v1': (total).toString(), 'v2': ((pct * 100).round()).toString()}),
                    style: DbType.caption.copyWith(color: c.textMuted),
                  ),
                ],
              ),
            ),
            if (isFocus)
              DbPill(
                label: isAr ? 'ركّز' : context.t('auto.focus'),
                icon: LucideIcons.star,
                color: c.warning,
                filled: true,
              ),
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
              DbSpace.x4, DbSpace.x2, DbSpace.x4, DbSpace.x8),
          children: [
            // Progress bar
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                value: pct,
                minHeight: 5,
                backgroundColor: c.surfaceAlt,
                valueColor: AlwaysStoppedAnimation(accent),
              ),
            ),
            const SizedBox(height: DbSpace.x5),

            if (gateGroups.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: DbSpace.x10),
                child: Center(
                  child: Text(
                    isAr
                        ? 'لا توجد دروس في هذا الكتاب بعد.'
                        : context.t('auto.no_lessons_in_this_book_yet'),
                    style: DbType.body.copyWith(color: c.textMuted),
                  ),
                ),
              )
            else
              for (final g in gateGroups) ...[
                _UnitBand(
                  unit: Map<String, dynamic>.from(g['unit'] as Map? ?? {}),
                  gates: (g['gates'] as List?)?.cast<Map>() ?? const [],
                  isAr: isAr,
                  accent: accent,
                  currentGateId: currentGateId,
                  onGateTap: _openGate,
                ),
                const SizedBox(height: DbSpace.x6),
              ],

            // Next term door
            if (nextTerm != null) ...[
              const SizedBox(height: DbSpace.x3),
              _NextTermDoor(
                isAr: isAr,
                term: nextTerm,
                onOpen: () => _openNextTerm(nextTerm['id'].toString()),
              ),
            ],

            // Footer hint
            const SizedBox(height: DbSpace.x5),
            Center(
              child: Text(
                isFocus
                    ? (isAr
                        ? '⭐ هذا الكتاب متأخر — إكماله يوازن تقدمك.'
                        : context.t(
                            'auto.this_book_is_behind_finishing_it_will_balance_your_progress'))
                    : (isAr
                        ? 'واصل. كل بوابة تبني على ما قبلها.'
                        : context.t(
                            'auto.keep_going_every_gate_builds_on_the_last')),
                textAlign: TextAlign.center,
                style: DbType.caption.copyWith(color: c.textFaint),
              ),
            ),
          ],
        ),
      ),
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
//  One unit: header + horizontal track of gate tiles
// ═══════════════════════════════════════════════════════════════════
class _UnitBand extends StatelessWidget {
  const _UnitBand({
    required this.unit,
    required this.gates,
    required this.isAr,
    required this.accent,
    required this.currentGateId,
    required this.onGateTap,
  });

  final Map<String, dynamic> unit;
  final List<Map> gates;
  final bool isAr;
  final Color accent;
  final String? currentGateId;
  final void Function(Map<String, dynamic>) onGateTap;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final title = (isAr ? unit['title_ar'] : unit['title_en']) ??
        unit['title_en'] ??
        unit['title_ar'] ??
        'Unit';
    final complete = unit['complete'] == true;
    final passedCount = (unit['passed_count'] as num?)?.toInt() ??
        gates.where((g) => g['passed'] == true).length;
    final gateCount = (unit['gate_count'] as num?)?.toInt() ?? gates.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header row
        Padding(
          padding: const EdgeInsets.only(bottom: DbSpace.x3),
          child: Row(
            children: [
              Flexible(
                child: Text(
                  title.toString().toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: DbType.label.copyWith(
                    color: c.textMuted,
                    letterSpacing: 1.6,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (complete) ...[
                const SizedBox(width: DbSpace.x2),
                DbPill(
                  label: isAr ? 'مكتمل' : context.t('today.complete').toUpperCase(),
                  icon: LucideIcons.check,
                  color: c.success,
                  filled: true,
                ),
              ],
              const SizedBox(width: DbSpace.x2),
              Expanded(child: Container(height: 1, color: c.border)),
              const SizedBox(width: DbSpace.x2),
              Text('$passedCount / $gateCount',
                  style: DbType.label.copyWith(color: c.textFaint)),
            ],
          ),
        ),

        // Horizontal track
        SizedBox(
          height: 165,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(DbSpace.x2, 46, DbSpace.x2, 8),
            itemCount: gates.length,
            separatorBuilder: (_, __) => const SizedBox(width: 18),
            itemBuilder: (context, i) {
              final g = Map<String, dynamic>.from(gates[i]);
              final isCurrent = g['lesson_id']?.toString() == currentGateId;
              final prev =
                  i > 0 ? Map<String, dynamic>.from(gates[i - 1]) : null;
              return _GateTile(
                gate: g,
                isCurrent: isCurrent,
                accent: accent,
                isAr: isAr,
                prev: prev,
                onTap: () => onGateTap(g),
              );
            },
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  One gate tile
// ═══════════════════════════════════════════════════════════════════
class _GateTile extends StatelessWidget {
  const _GateTile({
    required this.gate,
    required this.isCurrent,
    required this.accent,
    required this.isAr,
    required this.onTap,
    this.prev,
  });

  final Map<String, dynamic> gate;
  final bool isCurrent;
  final Color accent;
  final bool isAr;
  final Map<String, dynamic>? prev;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final passed = gate['passed'] == true;
    final unlocked = gate['unlocked'] == true;
    final starred = gate['starred'] == true;
    final index = (gate['index'] as num?)?.toInt() ?? 1;
    final title = (isAr ? gate['title_ar'] : gate['title_en']) ??
        gate['title_en'] ??
        gate['title_ar'] ??
        'Gate $index';

    // Colours — matching React's tone map
    late Color bg, border, fg, iconColor;
    late IconData icon;
    BoxShadow? glow;

    if (passed) {
      bg = const Color(0xFF10B981);
      border = const Color(0xFF059669);
      fg = Colors.white;
      icon = LucideIcons.check;
      iconColor = Colors.white;
    } else if (isCurrent || unlocked) {
      bg = const Color(0xFFFBBF24);
      border = const Color(0xFFF59E0B);
      fg = const Color(0xFF451A03);
      icon = LucideIcons.play;
      iconColor = const Color(0xFF451A03);
      if (isCurrent) {
        glow = BoxShadow(
          color: const Color(0xFFFDE68A).withValues(alpha: 0.9),
          blurRadius: 20,
          spreadRadius: 4,
        );
      }
    } else {
      bg = c.surfaceAlt;
      border = c.border;
      fg = c.textFaint;
      icon = LucideIcons.lock;
      iconColor = c.textFaint;
    }

    final prevPassed = prev?['passed'] == true;
    final connectorColor = prev == null
        ? null
        : (prevPassed && passed
            ? const Color(0xFF10B981)
            : (prevPassed ? const Color(0xFFFBBF24) : c.border));

    return SizedBox(
      width: 92,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          // Connector rail to previous tile
          if (connectorColor != null)
            Positioned(
              left: -22,
              top: 33,
              child: Container(
                width: 22,
                height: 4,
                decoration: BoxDecoration(
                  color: connectorColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // The tile itself
              GestureDetector(
                onTap: (passed || unlocked) ? onTap : null,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 66,
                      height: 66,
                      decoration: BoxDecoration(
                        color: bg,
                        shape: BoxShape.circle,
                        border: Border.all(color: border, width: 3),
                        boxShadow: [
                          if (glow != null) glow,
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.10),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('$index',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                color: fg,
                                height: 1.0,
                              )),
                          const SizedBox(height: 2),
                          EryduSymbol(icon: icon, size: 22, color: iconColor),
                        ],
                      ),
                    ),
                    if (starred && !passed)
                      Positioned(
                        top: -2,
                        right: -2,
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: c.surface,
                            shape: BoxShape.circle,
                          ),
                          child: EryduSymbol(
                              icon: LucideIcons.star,
                              size: 14,
                              color: c.warning),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              // Label
              SizedBox(
                width: 90,
                child: Text(
                  title.toString(),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: DbType.label.copyWith(
                    color: c.textMuted,
                    fontSize: 10,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),

          // Character sprite on the current gate
          if (isCurrent)
            Positioned(
              top: -30,
              child: IgnorePointer(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 44,
                      height: 30,
                      child: CustomPaint(
                        painter: _MiniRiderPainter(),
                      ),
                    ),
                    // Pointer triangle
                    CustomPaint(
                      size: const Size(10, 6),
                      painter: _TriangleDown(color: const Color(0xFFF59E0B)),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  Next term door
// ═══════════════════════════════════════════════════════════════════
class _NextTermDoor extends StatelessWidget {
  const _NextTermDoor({
    required this.isAr,
    required this.term,
    required this.onOpen,
  });

  final bool isAr;
  final Map term;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    final unlocked = term['unlocked'] == true;
    final termName = (isAr ? term['term_name_ar'] : term['term_name_en']) ??
        term['term_name_en'] ??
        term['term_name_ar'] ??
        'Next term';
    final unlockPct = ((term['unlock_percent'] as num?) ?? 0.5).toDouble();

    if (unlocked) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onOpen,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: DbSpace.x4),
            decoration: BoxDecoration(
              color: c.success.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: c.success.withValues(alpha: 0.5),
                width: 2,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const EryduArt('unlock', size: 26, fallback: '🔓'),
                const SizedBox(width: DbSpace.x2),
                Text(
                  isAr ? 'افتح $termName' : context.t('ui.open', {'v0': (termName).toString()}),
                  style: DbType.title.copyWith(color: c.success),
                ),
                const SizedBox(width: 4),
                Icon(
                  isAr ? LucideIcons.chevronLeft : LucideIcons.chevronRight,
                  size: 16,
                  color: c.success,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: DbSpace.x4),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.border, width: 2),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(LucideIcons.lock, size: 14, color: c.textFaint),
          const SizedBox(width: DbSpace.x2),
          Flexible(
            child: Text(
              isAr
                  ? 'أكمل ${(unlockPct * 100).round()}٪ من هذا الفصل لفتح $termName'
                  : context.t('ui.reach_of_this_term_to_open', {'v0': ((unlockPct * 100).round()).toString(), 'v1': (termName).toString()}),
              textAlign: TextAlign.center,
              style: DbType.caption.copyWith(color: c.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════
//  Painters
// ═══════════════════════════════════════════════════════════════════
class _MiniRiderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.height / 60;
    canvas.save();
    canvas.translate(size.width / 2, size.height * 0.82);
    canvas.scale(scale * 1.05, scale * 1.05);
    drawBroomrider(
      canvas,
      0,
      0,
      0, // static — no ticker to save CPU
      0,
      0.35,
      variant: seeker,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MiniRiderPainter old) => false;
}

class _TriangleDown extends CustomPainter {
  _TriangleDown({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _TriangleDown old) => old.color != color;
}
