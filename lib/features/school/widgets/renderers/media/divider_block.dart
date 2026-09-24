import 'package:flutter/material.dart';
import '../../../../../widgets/db/db.dart';

/// Renders `type: 'divider'` blocks.
class DividerBlock extends StatelessWidget {
  const DividerBlock({super.key, required this.payload, required this.rtl});
  final Map<String, dynamic> payload;
  final bool rtl;

  @override
  Widget build(BuildContext context) {
    final c = DbColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: DbSpace.x4),
      child: Container(height: 1, color: c.border),
    );
  }
}
