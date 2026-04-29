import '../../supabase/supabase_client.dart';
import '../models/models.dart';

class SupabaseTelemetryService {
  SupabaseTelemetryService._();
  static final instance = SupabaseTelemetryService._();

  // ─── Sessions ──────────────────────────────────────────────

  Future<String> createSession({
    required String systemId,
    required String trackName,
    required String car,
    String sessionType = 'Race',
  }) async {
    final response = await AppSupabase.client.from('sessions').insert({
      'system_id': systemId,
      'track_name': trackName,
      'car': car,
      'session_type': sessionType,
      'is_live': true,
      'is_demo': false,
    }).select('id').single();

    return response['id'] as String;
  }

  Future<void> endSession(
    String sessionId, {
    int? totalLaps,
    int? bestLapMs,
    int? finishPosition,
  }) async {
    final updates = <String, dynamic>{
      'is_live': false,
      'ended_at': DateTime.now().toIso8601String(),
    };
    if (totalLaps != null) updates['total_laps'] = totalLaps;
    if (bestLapMs != null) updates['best_lap_ms'] = bestLapMs;
    if (finishPosition != null) updates['finish_position'] = finishPosition;

    await AppSupabase.client
        .from('sessions')
        .update(updates)
        .eq('id', sessionId);
  }

  // ─── Laps ──────────────────────────────────────────────────

  Future<Lap> insertLap(Lap lap) async {
    final response = await AppSupabase.client
        .from('laps')
        .insert(lap.toJson())
        .select()
        .single();

    return Lap.fromJson(response);
  }

  Future<List<Lap>> getLapsForSession(String sessionId) async {
    final response = await AppSupabase.client
        .from('laps')
        .select()
        .eq('session_id', sessionId)
        .order('lap_number');

    return (response as List).map((e) => Lap.fromJson(e)).toList();
  }

  // ─── Telemetry Samples ────────────────────────────────────

  Future<void> insertSamples(String lapId, List<TelemetryPoint> points) async {
    if (points.isEmpty) return;

    final rows = points.map((p) {
      return {
        'lap_id': lapId,
        'track_position': p.distance,
        'speed_kmh': p.speed,
        'throttle_pct': p.throttle,
        'brake_pct': p.braking,
        'gear': p.gear,
      };
    }).toList();

    await AppSupabase.client.from('telemetry_samples').insert(rows);
  }

  Future<List<TelemetryPoint>> getSamplesForLap(String lapId) async {
    final response = await AppSupabase.client
        .from('telemetry_samples')
        .select()
        .eq('lap_id', lapId)
        .order('track_position');

    return (response as List).map((e) {
      return TelemetryPoint(
        distance: (e['track_position'] as num).toDouble(),
        speed: (e['speed_kmh'] as num?)?.toDouble() ?? 0,
        braking: (e['brake_pct'] as num?)?.toDouble() ?? 0,
        throttle: (e['throttle_pct'] as num?)?.toDouble() ?? 0,
        diffToRef: 0,
        gear: (e['gear'] as int?) ?? 0,
      );
    }).toList();
  }

  // ─── Coaching Messages ────────────────────────────────────

  Future<CoachingMessage> insertCoachingMessage(CoachingMessage msg) async {
    final response = await AppSupabase.client
        .from('coaching_messages')
        .insert(msg.toJson())
        .select()
        .single();

    return CoachingMessage.fromJson(response);
  }

  Future<List<CoachingMessage>> getCoachingForSession(
    String sessionId, {
    bool? isLive,
  }) async {
    var query = AppSupabase.client
        .from('coaching_messages')
        .select()
        .eq('session_id', sessionId);

    if (isLive != null) {
      query = query.eq('is_live', isLive);
    }

    final response = await query.order('created_at');
    return (response as List).map((e) => CoachingMessage.fromJson(e)).toList();
  }

  // ─── Session History ──────────────────────────────────────

  Future<List<Map<String, dynamic>>> getSessionHistory(String systemId) async {
    final response = await AppSupabase.client
        .from('sessions')
        .select()
        .eq('system_id', systemId)
        .eq('is_demo', false)
        .order('date', ascending: false);

    return List<Map<String, dynamic>>.from(response);
  }
}
