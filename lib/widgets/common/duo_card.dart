import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

class DuoCard extends StatelessWidget {
  const DuoCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.bg,
    this.border,
    this.selected = false,
  });
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final Color? bg;
  final Color? border;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final bgC = selected ? AppColors.skyLight : (bg ?? Colors.white);
    final borderC =
        selected ? AppColors.skyBorder : (border ?? AppColors.neutral200);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          color: bgC,
          borderRadius: BorderRadius.circular(14),
          border: Border(
            top: BorderSide(color: borderC, width: 2),
            left: BorderSide(color: borderC, width: 2),
            right: BorderSide(color: borderC, width: 2),
            bottom: BorderSide(color: borderC, width: 4),
          ),
        ),
        child: child,
      ),
    );
  }
}

class DuoProgress extends StatelessWidget {
  const DuoProgress({
    super.key,
    required this.value,
    this.height = 16,
    this.color,
  });
  final double value;
  final double height;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: AppColors.neutral200,
        borderRadius: BorderRadius.circular(height / 2),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(height / 2),
        child: Align(
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: value.clamp(0.0, 1.0),
            child: Container(color: color ?? AppColors.green),
          ),
        ),
      ),
    );
  }
}
