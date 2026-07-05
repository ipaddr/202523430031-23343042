import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

/// Buka foto fullscreen dengan pinch-zoom.
void showImageViewer(BuildContext context, String source) {
  showDialog<void>(
    context: context,
    barrierColor: Colors.black87,
    builder: (context) => GestureDetector(
      onTap: () => Navigator.pop(context),
      child: Stack(
        children: [
          Center(
            child: InteractiveViewer(
              maxScale: 5,
              child: AppImage(
                source: source,
                fit: BoxFit.contain,
                radius: 0,
                tappable: false,
              ),
            ),
          ),
          Positioned(
            top: 40,
            right: 16,
            child: IconButton.filled(
              style: IconButton.styleFrom(backgroundColor: Colors.black45),
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close, color: Colors.white),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Menampilkan foto dari URL (cached) atau path file lokal
/// (foto mode demo/offline), dengan placeholder & error state.
/// Ketuk untuk membuka fullscreen (kecuali [tappable] false).
class AppImage extends StatelessWidget {
  const AppImage({
    super.key,
    required this.source,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.radius = 14,
    this.tappable = true,
  });

  final String source;
  final double? width;
  final double? height;
  final BoxFit fit;
  final double radius;
  final bool tappable;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: width,
      height: height,
      color: AppColors.skeleton,
      child: const Icon(
        Icons.image_outlined,
        color: AppColors.textTertiary,
        size: 30,
      ),
    );

    Widget image;
    if (source.startsWith('http')) {
      image = CachedNetworkImage(
        imageUrl: source,
        width: width,
        height: height,
        fit: fit,
        placeholder: (_, _) => placeholder,
        errorWidget: (_, _, _) => placeholder,
      );
    } else if (File(source).existsSync()) {
      image = Image.file(
        File(source),
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, _, _) => placeholder,
      );
    } else {
      image = placeholder;
    }

    final clipped = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: image,
    );

    if (!tappable) return clipped;
    return GestureDetector(
      onTap: () => showImageViewer(context, source),
      child: clipped,
    );
  }
}
