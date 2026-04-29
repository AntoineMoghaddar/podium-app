import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../mock/demo_data.dart';
import '../services/supabase_telemetry_service.dart';
import '../../supabase/supabase_client.dart';

// ─── Data source toggle ─────────────────────────────────────────

enum DataSource { demo, live }

final dataSourceProvider = StateProvider<DataSource>((ref) => DataSource.demo);

// ─── Telemetry Sessions ─────────────────────────────────────────

final telemetrySessionsProvider = FutureProvider<List<TelemetrySession>>((ref) async {
  final source = ref.watch(dataSourceProvider);

  if (source == DataSource.demo || !AppSupabase.isInitialized) {
    return DemoData.telemetrySessions;
  }

  // Fetch live sessions from Supabase and convert to TelemetrySession
  final service = SupabaseTelemetryService.instance;
  // TODO: get systemId from auth state
  final sessions = await service.getSessionHistory('');

  return sessions.map((s) {
    return TelemetrySession(
      id: s['id'] as String,
      trackName: s['track_name'] as String,
      car: s['car'] as String,
      date: DateTime.parse(s['date'] as String),
      lapCount: s['total_laps'] as int? ?? 0,
      bestLapTime: (s['best_lap_ms'] as int? ?? 0) / 1000.0,
    );
  }).toList();
});

final selectedTelemetrySessionProvider = StateProvider<TelemetrySession?>((ref) => null);

/// Current telemetry metric being viewed
enum TelemetryMetric { braking, speed, throttle, diffToRef }

final telemetryMetricProvider = StateProvider<TelemetryMetric>((ref) {
  return TelemetryMetric.speed;
});

// ─── Telemetry samples for a specific lap ───────────────────────

final lapTelemetrySamplesProvider = FutureProvider.family<List<TelemetryPoint>, String>((ref, lapId) async {
  final service = SupabaseTelemetryService.instance;
  return service.getSamplesForLap(lapId);
});
