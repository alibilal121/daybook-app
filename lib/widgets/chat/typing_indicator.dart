import 'package:flutter/material.dart';

import '../db/db.dart';

/// "Someone is typing…" as an actual bubble at the bottom of the thread,
/// shaped like a received message, instead of a text line buried in the
/// app bar subtitle where it's easy to miss.
class TypingIndicatorBubble extends StatefulWidget {
  const TypingIndicatorBubble({super.key});

  @override
  State<TypingIndicatorBubble> createState() => _TypingIndicatorBubbleState();
}

class _TypingIndicatorBubbleState extends State<TypingIndicatorBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// A gentle bounce for dot [i], phase-offset so the three dots ripple
  /// rather than pulse in unison.
  double _liftFor(double t, int i) {
    final phased = (t + (i * 0.18)) % 1.0;
    final tri = phased < 0.5 ? phased * 2 : (1 - phased) * 2;
    return Curves.easeInOut.transform(tri);
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);

    return Padding(
      padding: const EdgeInsetsDirectional.only(
        top: DbSpace.x1,
        // Extra breathing room below — this is the last item in the list,
        // sitting right above the composer, and the default x1 (4px) left
        // it looking cramped/half-hidden against the composer's top edge.
        bottom: DbSpace.x3,
        end: 60,
        start: DbSpace.x1,
      ),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: DbSpace.x4,
            vertical: DbSpace.x3 + 2,
          ),
          decoration: BoxDecoration(
            color: c.surface,
            border: Border.all(color: c.border),
            borderRadius: const BorderRadiusDirectional.only(
              topStart: Radius.circular(18.0),
              topEnd: Radius.circular(18.0),
              bottomEnd: Radius.circular(18.0),
              bottomStart: Radius.circular(4),
            ),
          ),
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final t = _controller.value;
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(3, (i) {
                  final lift = _liftFor(t, i);
                  return Padding(
                    padding: EdgeInsetsDirectional.only(start: i == 0 ? 0 : 5),
                    child: Transform.translate(
                      offset: Offset(0, -lift * 3),
                      child: Opacity(
                        opacity: 0.45 + lift * 0.55,
                        child: Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: c.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              );
            },
          ),
        ),
      ),
    );
  }
}