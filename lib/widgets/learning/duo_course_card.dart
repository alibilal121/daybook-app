import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../models/course.dart';
import '../../theme/duolingo_theme.dart';

/// Duolingo-style course card — 3D border, big image, green checkmark if active.
class DuoCourseCard extends StatelessWidget {
  const DuoCourseCard({
    super.key,
    required this.course,
    required this.onTap,
    this.isActive = false,
  });
  final Course course;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return DuoCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Checkmark (only when active)
          SizedBox(
            height: 28,
            width: double.infinity,
            child: Align(
              alignment: Alignment.topRight,
              child: isActive
                  ? Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: DuoPalette.greenDark,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Icon(
                        LucideIcons.check,
                        color: Colors.white,
                        size: 16,
                      ),
                    )
                  : null,
            ),
          ),

          // Icon tile
          Container(
            width: 93,
            height: 70,
            decoration: BoxDecoration(
              color: DuoPalette.skyLight,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: DuoPalette.slate200),
            ),
            child: Center(
              child: Text(
                course.icon,
                style: const TextStyle(fontSize: 40),
              ),
            ),
          ),

          const SizedBox(height: 10),

          // Title
          Text(
            course.name,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: DuoPalette.neutral700,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}
