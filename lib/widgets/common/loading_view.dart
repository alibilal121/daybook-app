import 'package:flutter/material.dart';
import '../db/db_shimmer_loading.dart';
import '../../theme/app_theme.dart';

class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.message});
  final String? message;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const DbPageShimmer(rows: 5),
          if (message != null) ...[
            const SizedBox(height: 16),
            Text(message!, style: AppText.body(p.slate)),
          ],
        ],
      ),
    );
  }
}
