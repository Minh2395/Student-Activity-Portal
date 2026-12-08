import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../data/datasources/remote/api_config.dart';

class ActivityImageView extends StatelessWidget {
  final String path;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget? fallback;

  const ActivityImageView({
    super.key,
    required this.path,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.fallback,
  });

  Widget _defaultFallback() {
    return fallback ??
        Container(
          width: width,
          height: height,
          color: Colors.grey.shade200,
          alignment: Alignment.center,
          child: const Icon(Icons.image, size: 36),
        );
  }

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb && File(path).existsSync()) {
      return Image.file(
        File(path),
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, _, _) => _defaultFallback(),
      );
    }

    return Image.asset(
      path,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, _, _) => Image.network(
        ApiConfig.imageUrl(path),
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, _, _) => _defaultFallback(),
      ),
    );
  }
}
