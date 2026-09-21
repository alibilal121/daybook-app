import 'package:flutter/material.dart';
import '../../theme/tokens.dart';

/// The bookmark ribbon — the app's one motif.
///
/// Amber tab that marks "you are here". Animated with a slight overshoot
/// when the active destination changes, so it feels like a ribbon settling
/// into a page.
class DbRibbon extends StatelessWidget {
  /// Horizontal alignment (0..1). Use for the bottom nav — 0.5 centers it.
  final double? alignX;

  /// Which orientation. Vertical for a sidebar row.
  final Axis axis;

  const DbRibbon.horizontal({super.key, this.alignX})
      : axis = Axis.horizontal;

  const DbRibbon.vertical({super.key})
      : axis = Axis.vertical,
        alignX = null;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    if (axis == Axis.horizontal) {
      return Container(
        width: 22,
        height: 3,
        decoration: BoxDecoration(
          color: c.ribbon,
          borderRadius: BorderRadius.circular(2),
        ),
      );
    }
    return Container(
      width: 3,
      height: 20,
      decoration: BoxDecoration(
        color: c.ribbon,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}
