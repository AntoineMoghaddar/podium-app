import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme/app_colors.dart';
import '../../core/widgets/widgets.dart';
import '../../data/repositories/race_provider.dart';

class RacePerformanceScreen extends ConsumerWidget {
  const RacePerformanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final track = ref.watch(selectedTrackProvider);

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
                  IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.go('/home')),
                  const Spacer(),
                ],
              ),
              const Spacer(flex: 1),
              const SectionLabel('RACE PERFORMANCE'),
              const SizedBox(height: 24),
              // Car badge placeholder
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.surfaceLight,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Icon(Icons.directions_car, color: AppColors.cyan, size: 32),
              ),
              const SizedBox(height: 8),
              Text(
                track?.name ?? 'Track',
                style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 24),
              // Qualifying -> Finish
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _positionBadge('P4', 'Qualified', AppColors.textSecondary),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Icon(Icons.arrow_forward, color: AppColors.textDim, size: 20),
                  ),
                  _positionBadge('P2', 'Finished', AppColors.cyan),
                ],
              ),
              const SizedBox(height: 32),
              // Stats
              Row(
                children: [
                  Expanded(child: _statCard('Clean Laps', '16 / 18')),
                  const SizedBox(width: 12),
                  Expanded(child: _statCard('Fastest Lap', '1:47.891', highlight: true)),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: _statCard('Total Laps', '18')),
                  const SizedBox(width: 12),
                  Expanded(child: _statCard('Best Position', 'P2')),
                ],
              ),
              const Spacer(flex: 2),
              PodiumButton(
                label: 'Back to Home',
                expanded: true,
                onPressed: () => context.go('/home'),
              ),
              const SizedBox(height: 12),
              PodiumOutlinedButton(
                label: 'View Telemetry',
                expanded: true,
                onPressed: () => context.push('/telemetry/sessions'),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _positionBadge(String pos, String label, Color color) {
    return Column(
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withValues(alpha: 0.12),
            border: Border.all(color: color, width: 1.5),
          ),
          child: Center(
            child: Text(pos, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: color)),
          ),
        ),
        const SizedBox(height: 6),
        Text(label, style: TextStyle(fontSize: 12, color: color)),
      ],
    );
  }

  Widget _statCard(String label, String value, {bool highlight = false}) {
    return PodiumCard(
      borderColor: highlight ? AppColors.cyan.withValues(alpha: 0.3) : null,
      child: Column(
        children: [
          Text(label, style: TextStyle(fontSize: 11, color: highlight ? AppColors.cyan : AppColors.textDim)),
          const SizedBox(height: 6),
          Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: highlight ? AppColors.cyan : AppColors.textPrimary)),
        ],
      ),
    );
  }
}
