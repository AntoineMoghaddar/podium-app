import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../services/acc_websocket_service.dart';
import 'acc_connection_provider.dart';

// ─── Live Race State ────────────────────────────────────────────

class LiveRaceState {
  final int position;
  final int lapCount;
  final int totalLaps;
  final double speedKmh;
  final int gear;
  final double splinePosition;
  final int? currentLapTimeMs;
  final int? lastLapTimeMs;
  final int? bestLapTimeMs;
  final double? gapAhead;
  final double? gapBehind;
  final String sessionType;
  final String phase;
  final String trackName;
  final bool isActive;

  const LiveRaceState({
    this.position = 0,
    this.lapCount = 0,
    this.totalLaps = 0,
    this.speedKmh = 0,
    this.gear = 0,
    this.splinePosition = 0,
    this.currentLapTimeMs,
    this.lastLapTimeMs,
    this.bestLapTimeMs,
    this.gapAhead,
    this.gapBehind,
    this.sessionType = '',
    this.phase = '',
    this.trackName = '',
    this.isActive = false,
  });

  LiveRaceState copyWith({
    int? position,
    int? lapCount,
    int? totalLaps,
    double? speedKmh,
    int? gear,
    double? splinePosition,
    int? currentLapTimeMs,
    int? lastLapTimeMs,
    int? bestLapTimeMs,
    double? gapAhead,
    double? gapBehind,
    String? sessionType,
    String? phase,
    String? trackName,
    bool? isActive,
  }) {
    return LiveRaceState(
      position: position ?? this.position,
      lapCount: lapCount ?? this.lapCount,
      totalLaps: totalLaps ?? this.totalLaps,
      speedKmh: speedKmh ?? this.speedKmh,
      gear: gear ?? this.gear,
      splinePosition: splinePosition ?? this.splinePosition,
      currentLapTimeMs: currentLapTimeMs ?? this.currentLapTimeMs,
      lastLapTimeMs: lastLapTimeMs ?? this.lastLapTimeMs,
      bestLapTimeMs: bestLapTimeMs ?? this.bestLapTimeMs,
      gapAhead: gapAhead ?? this.gapAhead,
      gapBehind: gapBehind ?? this.gapBehind,
      sessionType: sessionType ?? this.sessionType,
      phase: phase ?? this.phase,
      trackName: trackName ?? this.trackName,
      isActive: isActive ?? this.isActive,
    );
  }

  String formatMs(int? ms) {
    if (ms == null || ms <= 0) return '--:--.---';
    final totalSeconds = ms / 1000.0;
    final m = totalSeconds ~/ 60;
    final s = totalSeconds % 60;
    return '$m:${s.toStringAsFixed(3).padLeft(6, '0')}';
  }

  String get lastLapFormatted => formatMs(lastLapTimeMs);
  String get bestLapFormatted => formatMs(bestLapTimeMs);
  String get currentLapFormatted => formatMs(currentLapTimeMs);
}

// ─── Live Race State Notifier ───────────────────────────────────

class LiveRaceNotifier extends StateNotifier<LiveRaceState> {
  final Ref ref;
  StreamSubscription<AccEvent>? _subscription;

  LiveRaceNotifier(this.ref) : super(const LiveRaceState()) {
    _subscription = ref.read(accWebSocketServiceProvider).events.listen(_onEvent);
  }

  void _onEvent(AccEvent event) {
    switch (event) {
      case AccRealtimeCarUpdate():
        // Only track the focused car (carIndex 0 or player car)
        // In single-player, the player is typically carIndex 0
        state = state.copyWith(
          position: event.position,
          lapCount: event.laps,
          speedKmh: event.speedKmh,
          gear: event.gear,
          splinePosition: event.splinePosition,
          currentLapTimeMs: event.currentLapTimeMs,
          lastLapTimeMs: event.lastLapTimeMs,
          bestLapTimeMs: event.bestLapTimeMs,
          gapAhead: event.gapAhead,
          gapBehind: event.gapBehind,
          isActive: true,
        );
      case AccSessionInfo():
        state = state.copyWith(
          sessionType: event.sessionType,
          phase: event.phase,
        );
      case AccTrackData():
        state = state.copyWith(trackName: event.trackName);
      case AccLapCompleted():
        break;
      case AccConnectionStatus():
        if (event.connected) {
          ref.read(activeSimSourceProvider.notifier).state = event.source;
        } else {
          state = state.copyWith(isActive: false);
          ref.read(activeSimSourceProvider.notifier).state = null;
        }
      case AccBroadcastingEvent():
        break;
      case AccLiveTelemetry():
        break; // handled by liveTelemetryProvider
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

final liveRaceStateProvider =
    StateNotifierProvider<LiveRaceNotifier, LiveRaceState>((ref) {
  return LiveRaceNotifier(ref);
});

// ─── Completed Laps ─────────────────────────────────────────────

class CompletedLapsNotifier extends StateNotifier<List<Lap>> {
  final Ref ref;
  StreamSubscription<AccEvent>? _subscription;
  String? _currentSessionId;

  CompletedLapsNotifier(this.ref) : super([]) {
    _subscription = ref.read(accWebSocketServiceProvider).events.listen(_onEvent);
  }

  set currentSessionId(String? id) => _currentSessionId = id;

  void _onEvent(AccEvent event) {
    if (event is AccLapCompleted) {
      state = [
        ...state,
        Lap(
          id: '',
          sessionId: _currentSessionId ?? '',
          lapNumber: event.lapNumber,
          lapTimeMs: event.laptimeMs,
          sector1Ms: event.splits.isNotEmpty ? event.splits[0] : null,
          sector2Ms: event.splits.length > 1 ? event.splits[1] : null,
          sector3Ms: event.splits.length > 2 ? event.splits[2] : null,
          isPersonalBest: event.isPersonalBest,
          position: event.position,
          gapAhead: event.gapAhead,
          gapBehind: event.gapBehind,
        ),
      ];
    }
  }

  void reset() {
    state = [];
    _currentSessionId = null;
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

final completedLapsProvider =
    StateNotifierProvider<CompletedLapsNotifier, List<Lap>>((ref) {
  return CompletedLapsNotifier(ref);
});

// ─── Live Telemetry (gauges) ────────────────────────────────────
// 30Hz throttle / brake / gear / RPM / speed / steering, fed from
// the bridge's ACC Shared Memory reader. Null until first packet.

class LiveTelemetryNotifier extends StateNotifier<AccLiveTelemetry?> {
  final Ref ref;
  StreamSubscription<AccEvent>? _subscription;

  LiveTelemetryNotifier(this.ref) : super(null) {
    _subscription = ref.read(accWebSocketServiceProvider).events.listen(_onEvent);
  }

  void _onEvent(AccEvent event) {
    if (event is AccLiveTelemetry) {
      state = event;
    } else if (event is AccConnectionStatus && !event.connected) {
      state = null;
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

final liveTelemetryProvider =
    StateNotifierProvider<LiveTelemetryNotifier, AccLiveTelemetry?>((ref) {
  return LiveTelemetryNotifier(ref);
});

// ─── Live Coaching Messages ─────────────────────────────────────

final liveCoachingMessagesProvider =
    StateNotifierProvider<LiveCoachingNotifier, List<CoachingMessage>>((ref) {
  return LiveCoachingNotifier();
});

class LiveCoachingNotifier extends StateNotifier<List<CoachingMessage>> {
  LiveCoachingNotifier() : super([]);

  void addMessage(CoachingMessage message) {
    state = [...state, message];
  }

  void reset() {
    state = [];
  }
}

// ─── Telemetry Sample Buffer ────────────────────────────────────
// Collects spline-position samples during a lap for downsampled storage

class TelemetrySampleBuffer {
  final List<TelemetryPoint> _samples = [];
  double _lastRecordedPosition = -1;
  static const double _minPositionDelta = 0.01; // ~1% of track = ~50-100 samples/lap

  void addSample(double splinePosition, double speedKmh, int gear) {
    if ((splinePosition - _lastRecordedPosition).abs() < _minPositionDelta) return;

    _samples.add(TelemetryPoint(
      distance: splinePosition,
      speed: speedKmh,
      braking: 0, // ACC broadcasting doesn't provide brake/throttle %
      throttle: 0,
      diffToRef: 0,
      gear: gear,
    ));
    _lastRecordedPosition = splinePosition;
  }

  List<TelemetryPoint> flush() {
    final result = List<TelemetryPoint>.from(_samples);
    _samples.clear();
    _lastRecordedPosition = -1;
    return result;
  }
}

final telemetrySampleBufferProvider = Provider<TelemetrySampleBuffer>((ref) {
  return TelemetrySampleBuffer();
});
