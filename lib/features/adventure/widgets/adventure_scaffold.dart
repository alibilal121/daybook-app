import 'package:flutter/material.dart';

import 'adventure_backdrop.dart';

/// Drop-in replacement for `Scaffold` that paints the adventure sky
/// behind the body. Keeps the AppBar as-is.
///
/// Usage: swap `return Scaffold(...)` → `return AdventureScaffold(...)`.
/// Remove any `backgroundColor:` line — the sky replaces it.
class AdventureScaffold extends StatelessWidget {
  const AdventureScaffold({
    super.key,
    this.appBar,
    required this.body,
    this.dim = 0.0,
  });

  final PreferredSizeWidget? appBar;
  final Widget body;
  final double dim;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Sky top color — visible behind the status bar and under the AppBar.
      backgroundColor: const Color(0xFF8FB8D8),
      appBar: appBar,
      body: Stack(
        fit: StackFit.expand,
        children: [
          AdventureBackdrop(dim: dim),
          body,
        ],
      ),
    );
  }
}
