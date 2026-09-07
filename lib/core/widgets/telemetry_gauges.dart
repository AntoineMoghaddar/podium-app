import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme/app_colors.dart';
import '../../data/repositories/live_race_provider.dart';

/// Compact gauge strip: throttle bar, brake bar, gear, RPM bar.
/// Renders nothing when no live telemetry has arrived yet (ACC not running).
class TelemetryGauges extends ConsumerWidget {
  const TelemetryGauges({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(liveTelemetryProvider);
    if (t == null) return const SizedBox.shrink();

    final rpmFraction = t.maxRpms != null && t.maxRpms! > 0
        ? (t.rpms / t.maxRpms!).clamp(0.0, 1.0)
        : 0.0;
    final isRedline = rpmFraction > 0.92;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          _PedalBar(label: 'THR', value: t.throttle, color: AppColors.green),
          const SizedBox(width: 10),
          _PedalBar(label: 'BRK', value: t.brake, color: AppColors.red),
          const SizedBox(width: 14),
          _GearBox(label: t.gearLabel),
          const SizedBox(width: 14),
          Expanded(
            child: _RpmBar(
              fraction: rpmFraction,
              rpms: t.rpms,
              redline: isRedline,
            ),
          ),
        ],
      ),
    );
  }
}

class _PedalBar extends StatelessWidget {
  final String label;
  final double value; // 0..1
  final Color color;

  const _PedalBar({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 9,
            color: AppColors.textDim,
            fontWeight: FontWeight.w600,
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          width: 16,
          height: 48,
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 60),
              width: 16,
              height: 48 * value.clamp(0.0, 1.0),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _GearBox extends StatelessWidget {
  final String label;
  const _GearBox({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 60,
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.cyanDim, width: 1.5),
      ),
      child: Center(
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            color: AppColors.cyan,
            fontFamily: 'monospace',
          ),
        ),
      ),
    );
  }
}

class _RpmBar extends StatelessWidget {
  final double fraction;
  final int rpms;
  final bool redline;

  const _RpmBar({
    required this.fraction,
    required this.rpms,
    required this.redline,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'RPM',
              style: TextStyle(
                fontSize: 9,
                color: AppColors.textDim,
                fontWeight: FontWeight.w600,
                letterSpacing: 1,
              ),
            ),
            Text(
              '$rpms',
              style: TextStyle(
                fontSize: 10,
                color: redline ? AppColors.red : AppColors.textSecondary,
                fontWeight: FontWeight.w700,
                fontFamily: 'monospace',
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Container(
          height: 14,
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(3),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: fraction.clamp(0.0, 1.0),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: redline
                          ? [AppColors.orange, AppColors.red]
                          : [AppColors.cyan, AppColors.cyanDim],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        // Redline pip strip
        SizedBox(
          height: 4,
          child: LayoutBuilder(
            builder: (context, c) {
              final pipCount = (c.maxWidth / 8).floor();
              return Row(
                children: List.generate(pipCount, (i) {
                  final pipFrac = i / pipCount;
                  final lit = pipFrac <= fraction;
                  Color pipColor = AppColors.surface;
                  if (lit) {
                    if (pipFrac > 0.92) {
                      pipColor = AppColors.red;
                    } else if (pipFrac > 0.78) {
                      pipColor = AppColors.orange;
                    } else {
                      pipColor = AppColors.cyan;
                    }
                  }
                  return Expanded(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 0.5),
                      color: pipColor,
                    ),
                  );
                }),
              );
            },
          ),
        ),
      ],
    );
  }
}
