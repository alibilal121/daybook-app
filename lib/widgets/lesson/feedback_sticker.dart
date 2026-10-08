import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// The Daybook character used in lessons (same artwork as the website):
/// state = idle | correct | wrong | completed.
class FeedbackSticker extends StatelessWidget {
  const FeedbackSticker({super.key, this.state = 'idle', this.size = 56});
  final String state;
  final double size;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
        'assets/svg/sticker/$state.svg',
        width: size,
        height: size,
        placeholderBuilder: (_) => SizedBox(width: size, height: size),
      );
}
