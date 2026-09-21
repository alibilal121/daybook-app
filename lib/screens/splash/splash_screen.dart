import 'package:flutter/material.dart';
import 'package:daybook_app/theme/tokens.dart';

import '../../widgets/brand/brand.dart';
import '../../widgets/db/db.dart';

/// Boot splash.
///
/// Flat `bg` background — no gradient wash. The mark and wordmark settle
/// in, then the bookmark ribbon (the app's "you are here" motif) eases
/// into place as the loading indicator. If the app isn't ready yet, the
/// ribbon holds with a slow breathing pulse instead of stopping dead.
class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.onAnimationComplete,
    this.holdUntilReady = false,
  });

  /// Fires once the entrance animation completes. Parent sets `_splashDone = true`.
  final VoidCallback onAnimationComplete;

  /// When true, the entrance completes but the ribbon keeps breathing —
  /// used when the app isn't ready yet.
  final bool holdUntilReady;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entrance;
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _entrance = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    _entrance.forward().whenComplete(widget.onAnimationComplete);
  }

  @override
  void dispose() {
    _entrance.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return ColoredBox(
      color: c.bg,
      child: Center(
        child: AnimatedBuilder(
          animation: Listenable.merge([_entrance, _pulse]),
          builder: (context, _) => _SplashContent(
            progress: _entrance.value,
            pulse: _pulse.value,
            holding: widget.holdUntilReady,
          ),
        ),
      ),
    );
  }
}

class _SplashContent extends StatelessWidget {
  const _SplashContent({
    required this.progress,
    required this.pulse,
    required this.holding,
  });

  final double progress;
  final double pulse;
  final bool holding;

  // Segment boundaries as fractions of the 700 ms entrance controller.
  static const _markEnd = 250 / 700;
  static const _wordEnd = 450 / 700;
  static const _ribbonEnd = 1.0;

  double _seg(double start, double end, {Curve curve = Curves.linear}) {
    final t = ((progress - start) / (end - start)).clamp(0.0, 1.0);
    return curve.transform(t);
  }

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);

    final markT = _seg(0, _markEnd, curve: DbMotion.easeOut);
    final wordT = _seg(_markEnd, _wordEnd, curve: DbMotion.easeOut);
    final ribbonFade = _seg(_wordEnd, _ribbonEnd, curve: DbMotion.easeOut);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Transform.scale(
          scale: 0.9 + markT * 0.1,
          child: Opacity(
            opacity: markT,
            child: const AppLogo(variant: AppLogoVariant.mark, size: 96),
          ),
        ),
        const SizedBox(height: DbSpace.x6),
        Transform.translate(
          offset: Offset(0, (1 - wordT) * 8),
          child: Opacity(
            opacity: wordT,
            child: Text(
              'Daybook',
              style: DbType.display.copyWith(
                color: c.text,
                letterSpacing: 2,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        const SizedBox(height: DbSpace.x5),
        Opacity(
          opacity: ribbonFade,
          child: Text(
            'دفتر اليوم',
            style: DbType.caption.copyWith(
              color: c.textFaint,
              letterSpacing: 0.6,
            ),
          ),
        ),
      ],
    );
  }
}
