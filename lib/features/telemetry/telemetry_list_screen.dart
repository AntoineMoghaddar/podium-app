import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme/app_colors.dart';
import '../../core/widgets/widgets.dart';
import '../../data/repositories/telemetry_provider.dart';

class TelemetryListScreen extends ConsumerWidget {
  const TelemetryListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionsAsync = ref.watch(telemetrySessionsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.pop()),
        title: const Text('TELEMETRY'),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionLabel('LATEST SESSIONS'),
            const SizedBox(height: 16),
            Expanded(
              child: sessionsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator(color: AppColors.cyan)),
                error: (e, _) => Center(child: Text('Error: $e', style: const TextStyle(color: AppColors.red))),
                data: (sessions) => ListView.separated(
                  itemCount: sessions.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) {
                    final s = sessions[i];
                    return PodiumCard(
                      onTap: () {
                        ref.read(selectedTelemetrySessionProvider.notifier).state = s;
                        context.push('/telemetry/detail/${s.id}/speed');
                      },
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: AppColors.surfaceLight,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.show_chart, color: AppColors.cyan, size: 24),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.trackName,
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${s.car} — ${s.lapCount} laps',
                                  style: const TextStyle(fontSize: 12, color: AppColors.textDim),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                s.bestLapFormatted,
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.cyan),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                s.dateFormatted,
                                style: const TextStyle(fontSize: 10, color: AppColors.textDim),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
