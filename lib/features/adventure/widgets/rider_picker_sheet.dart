import '../../../core/i18n/system_labels.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/i18n/l10n.dart';
import '../world/broomrider/br_painter.dart';
import '../world/broomrider/br_variants.dart';

Future<String?> showRiderPickerSheet(
  BuildContext context, {
  String? selected,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF0A0818),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _RiderPickerSheet(selected: selected),
  );
}

class _RiderPickerSheet extends StatefulWidget {
  const _RiderPickerSheet({this.selected});
  final String? selected;
  @override
  State<_RiderPickerSheet> createState() => _RiderPickerSheetState();
}

class _RiderPickerSheetState extends State<_RiderPickerSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late String _picked;

  static final _riders = <RiderVariant>[seeker, keeper, scholar];

  @override
  void initState() {
    super.initState();
    _picked = widget.selected ?? 'seeker';
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40, height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: const Color(0x66E8C87A),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(context.t('adv.character').toUpperCase(),
                style: const TextStyle(
                  fontSize: 11, letterSpacing: 2,
                  color: Color(0x66F0E4C8),
                  fontWeight: FontWeight.w700,
                )),
            const SizedBox(height: 12),
            SizedBox(
              height: 150,
              child: Row(
                children: _riders.map((r) {
                  final on = r.id == _picked;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: GestureDetector(
                        onTap: () => setState(() => _picked = r.id),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          decoration: BoxDecoration(
                            color: on
                                ? const Color(0x24E8C87A)
                                : const Color(0x8C0C0E1E),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: on ? const Color(0xF2E8C87A)
                                        : const Color(0x38E8C87A),
                              width: 2,
                            ),
                            boxShadow: on
                                ? [const BoxShadow(color: Color(0x40E8C87A), blurRadius: 30)]
                                : null,
                          ),
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: AnimatedBuilder(
                                    animation: _ctrl,
                                    builder: (context, _) => CustomPaint(
                                      painter: _RiderCardPainter(
                                        variant: r,
                                        t: _ctrl.value * 6.0,
                                        selected: on,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              if (on)
                                Positioned(
                                  top: 6, right: 6,
                                  child: Container(
                                    width: 20, height: 20,
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: LinearGradient(colors: [
                                        Color(0xFFE8A05C),
                                        Color(0xFFC4765A),
                                      ]),
                                    ),
                                    alignment: Alignment.center,
                                    child: const Text('\u2713',
                                        style: TextStyle(
                                          fontSize: 11, fontWeight: FontWeight.w900,
                                          color: Color(0xFF1A1208),
                                        )),
                                  ),
                                ),
                              Positioned(
                                left: 0, right: 0, bottom: 6,
                                child: Text(uiSystemLabel(context, r.label),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 10, fontWeight: FontWeight.w700,
                                      letterSpacing: 0.8,
                                      color: on
                                          ? const Color(0xFFF7E3B0)
                                          : const Color(0x8CF0E4C8),
                                    )),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      foregroundColor: const Color(0x8CF0E4C8),
                    ),
                    child: Text(context.t('adv.cancel')),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: () async {
                      // Persist the chosen rider variant — same key React uses.
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.setString('adventure_rider', _picked);
                      if (context.mounted) Navigator.pop(context, _picked);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE8C87A),
                      foregroundColor: const Color(0xFF0A0818),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    child:  Text(context.t('ui.select').toUpperCase(),
                        style: TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w800,
                          letterSpacing: 1.4,
                        )),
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

class _RiderCardPainter extends CustomPainter {
  _RiderCardPainter({
    required this.variant,
    required this.t,
    required this.selected,
  });

  final RiderVariant variant;
  final double t;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final W = size.width;
    final H = size.height;

    // Background radial
    final bgRect = Rect.fromCircle(
      center: Offset(W / 2, H * 0.45),
      radius: (W > H ? W : H) * 0.7,
    );
    final bg = RadialGradient(
      colors: [
        selected
            ? const Color(0x38E8C87A)
            : const Color(0x24785AC8),
        const Color(0x000A081A),
      ],
      stops: const [0.0, 1.0],
    ).createShader(bgRect);
    canvas.drawRect(Rect.fromLTWH(0, 0, W, H), Paint()..shader = bg);

    // Fit rider to ~90% of height
    final scale = (H * 0.95) / 90;
    canvas.save();
    canvas.translate(W / 2, H * 0.84);
    canvas.scale(scale, scale);
    drawBroomrider(canvas, 0, 0, t, 0, 0.2, variant: variant);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _RiderCardPainter old) =>
      old.t != t || old.selected != selected;
}


// ═══════════════════════════════════════════════════════════════════
//  Inline rider picker — matches React's RiderPicker.jsx
//  A 3-column row of square cards, each animating its rider.
// ═══════════════════════════════════════════════════════════════════
class RiderPickerInline extends StatefulWidget {
  const RiderPickerInline({
    super.key,
    required this.value,
    required this.onChange,
    this.label = 'Character',
  });

  final String value;
  final ValueChanged<String> onChange;
  final String label;

  static final List<RiderVariant> riders = <RiderVariant>[seeker, keeper, scholar];

  @override
  State<RiderPickerInline> createState() => _RiderPickerInlineState();
}

class _RiderPickerInlineState extends State<RiderPickerInline>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.label.isNotEmpty) ...[
          Text(
            widget.label.toUpperCase(),
            style: const TextStyle(
              fontSize: 11,
              letterSpacing: 2,
              color: Color(0x66F0E4C8),
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
        ],
        Row(
          children: RiderPickerInline.riders.map((r) {
            final on = r.id == widget.value;
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: AspectRatio(
                  aspectRatio: 1.0,
                  child: GestureDetector(
                    onTap: () => widget.onChange(r.id),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      decoration: BoxDecoration(
                        color: on
                            ? const Color(0x24E8C87A)
                            : const Color(0x8C0C0E1E),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: on
                              ? const Color(0xF2E8C87A)
                              : const Color(0x38E8C87A),
                          width: 2,
                        ),
                        boxShadow: on
                            ? const [
                                BoxShadow(
                                  color: Color(0x40E8C87A),
                                  blurRadius: 30,
                                ),
                              ]
                            : null,
                      ),
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: AnimatedBuilder(
                                animation: _ctrl,
                                builder: (context, _) => CustomPaint(
                                  painter: _RiderCardPainter(
                                    variant: r,
                                    t: _ctrl.value * 6.0,
                                    selected: on,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (on)
                            Positioned(
                              top: 6,
                              right: 6,
                              child: Container(
                                width: 20,
                                height: 20,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: LinearGradient(colors: [
                                    Color(0xFFE8A05C),
                                    Color(0xFFC4765A),
                                  ]),
                                ),
                                alignment: Alignment.center,
                                child: const Text(
                                  '\u2713',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF1A1208),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
