import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';

class SongCover extends StatelessWidget {
  const SongCover({
    super.key,
    required this.assetPath,
    required this.size,
    this.borderRadius = 16,
  });

  final String assetPath;
  final double size;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox.square(
        dimension: size,
        child: assetPath.isEmpty
            ? _placeholder()
            : Image.asset(
                assetPath,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => _placeholder(),
              ),
      ),
    );
  }

  Widget _placeholder() {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF39244E), Color(0xFF20182C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Icon(
        Icons.music_note_rounded,
        color: AppColors.primaryLight,
        size: size * 0.38,
      ),
    );
  }
}
