import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../../core/utils/url_helper.dart';

class CustomStartupImage extends StatelessWidget {
  final String? imagePath;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget? placeholder;

  const CustomStartupImage({
    super.key,
    required this.imagePath,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.placeholder,
  });

  @override
  Widget build(BuildContext context) {
    final fallback = placeholder ?? const Icon(Icons.broken_image_rounded);

    if (imagePath == null || imagePath!.trim().isEmpty) {
      return SizedBox(
        width: width,
        height: height,
        child: fallback,
      );
    }

    final resolved = UrlHelper.resolve(imagePath);
    if (resolved == null) {
      return SizedBox(
        width: width,
        height: height,
        child: fallback,
      );
    }

    // Network image (HTTP or HTTPS)
    if (UrlHelper.isNetworkUrl(resolved)) {
      return Image.network(
        resolved,
        width: width,
        height: height,
        fit: fit,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return SizedBox(
            width: width,
            height: height,
            child: Center(
              child: CircularProgressIndicator.adaptive(
                strokeWidth: 2,
                value: loadingProgress.expectedTotalBytes != null
                    ? loadingProgress.cumulativeBytesLoaded /
                        loadingProgress.expectedTotalBytes!
                    : null,
              ),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) {
          const prefix = 'https://lh3.googleusercontent.com/d/';
          if (resolved.startsWith(prefix)) {
            final fileId = resolved.substring(prefix.length);
            if (fileId.isNotEmpty) {
              return Image.network(
                'https://drive.google.com/thumbnail?id=$fileId&sz=w1600',
                width: width,
                height: height,
                fit: fit,
                errorBuilder: (_, _, _) => fallback,
              );
            }
          }
          return fallback;
        },
      );
    }

    // Asset image
    if (resolved.startsWith('assets/')) {
      return Image.asset(
        resolved,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) => fallback,
      );
    }

    // Local device file on mobile/desktop
    if (!kIsWeb) {
      try {
        final file = File(resolved);
        if (file.existsSync()) {
          return Image.file(
            file,
            width: width,
            height: height,
            fit: fit,
            errorBuilder: (context, error, stackTrace) => fallback,
          );
        }
      } catch (_) {}
    }

    return SizedBox(
      width: width,
      height: height,
      child: fallback,
    );
  }
}
