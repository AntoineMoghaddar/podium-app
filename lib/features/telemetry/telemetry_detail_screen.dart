import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme/app_colors.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';
import '../../data/repositories/telemetry_provider.dart';

class TelemetryDetailScreen extends ConsumerWidget {
  final String sessionId;
  final String metric;

  const TelemetryDetailScreen({
    super.key,
    required this.sessionId,
    required this.metric,
  });

  TelemetryMetric get _metric {
    switch (metric) {
      case 'braking': return TelemetryMetric.braking;
      case 'throttle': return TelemetryMetric.throttle;
      case 'diffToRef': return TelemetryMetric.diffToRef;
      default: return TelemetryMetric.speed;
    }
  }

  Color get _color {
    switch (_metric) {
      case TelemetryMetric.braking: return AppColors.red;
      case TelemetryMetric.speed: return AppColors.cyan;
      case TelemetryMetric.throttle: return AppColors.green;
      case TelemetryMetric.diffToRef: return AppColors.orange;
    }
  }

  String get _title {
    switch (_metric) {
      case TelemetryMetric.braking: return 'BRAKING';
      case TelemetryMetric.speed: return 'SPEED';
      case TelemetryMetric.throttle: return 'THROTTLE';
      case TelemetryMetric.diffToRef: return 'DIFF TO REF';
    }
  }

  double _extractValue(TelemetryPoint p) {
    switch (_metric) {
      case TelemetryMetric.braking: return p.braking;
      case TelemetryMetric.speed: return p.speed;
      case TelemetryMetric.throttle: return p.throttle;
      case TelemetryMetric.diffToRef: return p.diffToRef;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(selectedTelemetrySessionProvider);
    if (session == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: Text('Session not found')),
      );
    }

    final userSpots = session.userTrace
        .map((p) => FlSpot(p.distance * 100, _extractValue(p)))
        .toList();
    final refSpots = session.referenceTrace
        .map((p) => FlSpot(p.distance * 100, _extractValue(p)))
        .toList();

    final metrics = ['speed', 'braking', 'throttle', 'diffToRef'];

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              child: Row(
                children: [
                  IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.pop()),
                  const Spacer(),
                  Text(session.trackName, style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                  const Spacer(),
                  const VoiceOrb(size: 36),
                  const SizedBox(width: 8),
                ],
              ),
            ),

            // Segment indicators
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                children: List.generate(14, (i) {
                  final isActive = i < 8;
                  return Expanded(
                    child: Container(
                      height: 3,
                      margin: const EdgeInsets.symmetric(horizontal: 1),
                      color: isActive ? AppColors.cyan : AppColors.border,
                    ),
                  );
                }),
              ),
            ),

            // Current lap indicator
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceLight,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'LAP 8',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textPrimary, letterSpacing: 1),
                    ),
                  ),
                  const Spacer(),
                  Text(session.bestLapFormatted, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.cyan)),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Chart
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: TelemetryChart(
                  userSpots: userSpots,
                  referenceSpots: refSpots,
                  lineColor: _color,
                  refColor: AppColors.textDim,
                  height: double.infinity,
                ),
              ),
            ),

            // Metric label
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                _title,
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: _color,
                  letterSpacing: 4,
                ),
              ),
            ),

            // Metric tabs
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: metrics.map((m) {
                  final isActive = m == metric;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => context.go('/telemetry/detail/$sessionId/$m'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: isActive ? AppColors.cyan : Colors.transparent,
                              width: 2,
                            ),
                          ),
                        ),
                        child: Text(
                          m == 'diffToRef' ? 'Diff' : m[0].toUpperCase() + m.substring(1),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: isActive ? FontWeight.w700 : FontWeight.w400,
                            color: isActive ? AppColors.cyan : AppColors.textDim,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),

            // Back button
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: PodiumOutlinedButton(
                label: 'Back to sessions',
                expanded: true,
                onPressed: () => context.pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
