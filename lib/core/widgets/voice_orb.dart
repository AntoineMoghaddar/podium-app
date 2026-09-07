import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme/app_colors.dart';
import '../../data/repositories/coaching_provider.dart';

/// AI coach orb. Tap to mute/unmute the spoken coaching feedback.
/// Visual state reflects the current mute setting.
class VoiceOrb extends ConsumerWidget {
  final double size;
  final VoidCallback? onTap; // override; defaults to mute toggle

  const VoiceOrb({super.key, this.size = 56, this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final muted = ref.watch(coachMutedProvider);
    final icon = muted ? Icons.volume_off_rounded : Icons.mic_rounded;
    final mainColor = muted ? AppColors.textDim : AppColors.cyan;
    final dimColor = muted ? AppColors.textDim.withValues(alpha: 0.4) : AppColors.cyanDim;

    return GestureDetector(
      onTap: onTap ?? () => ref.read(coachMutedProvider.notifier).toggle(),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [mainColor, dimColor],
            center: const Alignment(0.1, -0.1),
          ),
          boxShadow: [
            if (!muted)
              BoxShadow(
                color: AppColors.cyan.withValues(alpha: 0.3),
                blurRadius: 20,
                spreadRadius: 2,
              ),
          ],
        ),
        child: Icon(
          icon,
          color: AppColors.background,
          size: size * 0.45,
        ),
      ),
    );
  }
}
