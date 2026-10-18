import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// The same lesson image widget accepts a remote URL or a downloaded file.
class ContentImage extends StatelessWidget {
  const ContentImage(this.url,
      {super.key,
      this.fit = BoxFit.contain,
      this.width,
      this.height,
      this.errorBuilder});
  final String url;
  final BoxFit fit;
  final double? width;
  final double? height;
  final ImageErrorWidgetBuilder? errorBuilder;

  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(url);
    final local = !kIsWeb && uri?.scheme == 'file';
    if (uri?.path.toLowerCase().endsWith('.svg') == true) {
      return local
          ? SvgPicture.file(File.fromUri(uri!),
              fit: fit,
              width: width,
              height: height,
              errorBuilder: errorBuilder)
          : SvgPicture.network(url,
              fit: fit,
              width: width,
              height: height,
              errorBuilder: errorBuilder);
    }
    final ImageProvider image;
    if (local) {
      image = FileImage(File.fromUri(uri!));
    } else {
      image = NetworkImage(url);
    }
    return Image(
      image: image,
      fit: fit,
      width: width,
      height: height,
      errorBuilder: errorBuilder,
    );
  }
}
