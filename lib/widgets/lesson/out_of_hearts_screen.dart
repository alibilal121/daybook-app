import 'dart:async';

import 'package:flutter/material.dart';

/// Full-screen out-of-hearts page — matches React Lesson.jsx `outOfHearts` branch.
///
/// Shows:
///   💔 big emoji
///   "Out of hearts" title
///   correct-answer summary line
///   all-empty heart row
///   countdown to next refill
///   optional paid refill button (when hearts_refill_cost_xp > 0)
///   Quit button
class OutOfHeartsScreen extends StatefulWidget {
  const OutOfHeartsScreen({
    super.key,
    required this.correctCount,
    required this.heartsMax,
    required this.refillCostXp,
    required this.refillMinutes,
    required this.refillAmount,
    this.nextRefillAt,
    required this.onRefill,
    required this.onQuit,
  });

  final int correctCount;
  final int heartsMax;
  final int refillCostXp; // 0 = auto-only
  final int refillMinutes;
  final int refillAmount;
  final DateTime? nextRefillAt;
  final Future<void> Function() onRefill;
  final VoidCallback onQuit;

  static const paper = Color(0xFFFAFAFA);
  static const ink = Color(0xFF18181B);
  static const slate = Color(0xFF71717A);
  static const line = Color(0xFFE4E4E7);
  static const primary = Color(0xFF059669);
  static const primaryDark = Color(0xFF047857);
  static const roseBg = Color(0xFFFFE4E6);
  static const roseBorder = Color(0xFFFECDD3);
  static const roseFg = Color(0xFFFDA4AF);

  @override
  State<OutOfHeartsScreen> createState() => _OutOfHeartsScreenState();
}

class _OutOfHeartsScreenState extends State<OutOfHeartsScreen> {
  Timer? _ticker;
  bool _refilling = false;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  String? _countdown() {
    final at = widget.nextRefillAt;
    if (at == null) return null;
    final diff = at.difference(DateTime.now());
    if (diff.isNegative) return '00:00';
    final m = diff.inMinutes;
    final s = diff.inSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  Future<void> _doRefill() async {
    if (_refilling) return;
    setState(() => _refilling = true);
    try {
      await widget.onRefill();
    } finally {
      if (mounted) setState(() => _refilling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final paid = widget.refillCostXp > 0;
    final remaining = _countdown();
    final waiting = remaining != null && remaining != '00:00';

    return Scaffold(
      backgroundColor: OutOfHeartsScreen.paper,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    '💔',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 96, height: 1.0),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Out of hearts',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.8,
                      color: OutOfHeartsScreen.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'You made ${widget.correctCount} correct '
                    'answer${widget.correctCount == 1 ? '' : 's'} before running out.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: OutOfHeartsScreen.slate,
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Empty heart row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(widget.heartsMax, (_) {
                      return Container(
                        width: 32,
                        height: 32,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: OutOfHeartsScreen.roseBg,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: OutOfHeartsScreen.roseBorder,
                            width: 2,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: const Text(
                          '♡',
                          style: TextStyle(
                            fontSize: 18,
                            color: OutOfHeartsScreen.roseFg,
                          ),
                        ),
                      );
                    }),
                  ),

                  // Countdown card
                  if (waiting) ...[
                    const SizedBox(height: 32),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 16,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: OutOfHeartsScreen.line,
                          width: 2,
                        ),
                      ),
                      child: Column(
                        children: [
                          const Text(
                            'NEXT HEART IN',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.6,
                              color: OutOfHeartsScreen.slate,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            remaining,
                            style: const TextStyle(
                              fontSize: 40,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -1.0,
                              color: OutOfHeartsScreen.primary,
                            ),
                          ),
                          if (widget.refillMinutes > 0) ...[
                            const SizedBox(height: 6),
                            Text(
                              '+${widget.refillAmount} heart'
                              '${widget.refillAmount == 1 ? '' : 's'} '
                              'every ${widget.refillMinutes} min',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: OutOfHeartsScreen.slate,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 32),

                  // Paid refill
                  if (paid)
                    SizedBox(
                      height: 56,
                      child: FilledButton(
                        onPressed: _refilling ? null : _doRefill,
                        style: FilledButton.styleFrom(
                          backgroundColor: OutOfHeartsScreen.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                          ),
                        ),
                        child: Text(
                          _refilling
                              ? 'Refilling...'
                              : '♥ Refill now — ${widget.refillCostXp} XP',
                        ),
                      ),
                    ),
                  if (paid) const SizedBox(height: 10),

                  // Quit
                  SizedBox(
                    height: 56,
                    child: OutlinedButton(
                      onPressed: widget.onQuit,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: OutOfHeartsScreen.slate,
                        side: const BorderSide(
                          color: OutOfHeartsScreen.line,
                          width: 2,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                      child: const Text('QUIT LESSON'),
                    ),
                  ),

                  const SizedBox(height: 20),
                  Text(
                    paid
                        ? 'Or wait ${waiting ? remaining : 'a bit'} for your next free heart.'
                        : 'Hearts refill automatically over time — no XP needed.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: OutOfHeartsScreen.slate,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
