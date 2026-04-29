import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme/app_colors.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';
import '../../data/repositories/race_provider.dart';

class QualifyingScreen extends ConsumerWidget {
  const QualifyingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final track = ref.watch(selectedTrackProvider);
    // Demo qualifying result
    const qualPos = 4;
    const lapTime = '1:48.234';
    const delta = '+0.312';
    const prevLap = '1:49.012';
    const fastestLap = '1:47.891';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const SizedBox(height: 16),
              Row(
                children: [
                  IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.pop()),
                  const Spacer(),
                  const VoiceOrb(size: 40),
                ],
              ),
              const Spacer(flex: 1),
              const SectionLabel('QUALIFYING RESULT'),
              const SizedBox(height: 16),
              // Position badge
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.cyan.withValues(alpha: 0.12),
                  border: Border.all(color: AppColors.cyan, width: 2),
                ),
                child: const Center(
                  child: Text(
                    'P$qualPos',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: AppColors.cyan,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                track?.name ?? 'Track',
                style: const TextStyle(fontSize: 16, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 20),
              const Text(
                lapTime,
                style: TextStyle(
                  fontSize: 52,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Qualified',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.green,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Delta: $delta',
                style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
              ),
              const Spacer(flex: 1),
              // Lap cards
              Row(
                children: [
                  Expanded(
                    child: PodiumCard(
                      child: Column(
                        children: [
                          const Text('Previous lap', style: TextStyle(fontSize: 11, color: AppColors.textDim)),
                          const SizedBox(height: 6),
                          const Text(prevLap, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: PodiumCard(
                      borderColor: AppColors.cyan.withValues(alpha: 0.4),
                      child: Column(
                        children: [
                          const Text('Fastest lap', style: TextStyle(fontSize: 11, color: AppColors.cyan)),
                          const SizedBox(height: 6),
                          const Text(fastestLap, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.cyan)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const Spacer(flex: 1),
              PodiumButton(
                label: 'Start Race',
                expanded: true,
                onPressed: () => context.push('/race/live'),
              ),
              const SizedBox(height: 16),
              PodiumOutlinedButton(
                label: 'Back to tracks',
                expanded: true,
                onPressed: () => context.pop(),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}
