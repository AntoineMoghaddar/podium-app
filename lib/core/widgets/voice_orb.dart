import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';

/// The AI voice assistant orb button
class VoiceOrb extends StatelessWidget {
  final double size;
  final VoidCallback? onTap;

  const VoiceOrb({super.key, this.size = 56, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const RadialGradient(
            colors: [AppColors.cyan, AppColors.cyanDim],
            center: Alignment(0.1, -0.1),
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.cyan.withValues(alpha: 0.3),
              blurRadius: 20,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Icon(
          Icons.mic_rounded,
          color: AppColors.background,
          size: size * 0.45,
        ),
      ),
    );
  }
}
