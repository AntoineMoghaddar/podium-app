import 'dart:async';
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';

// ─── Connection State ───────────────────────────────────────────

enum AccConnectionState { disconnected, connecting, connected, error }

// ─── ACC Event Types (sealed class hierarchy) ───────────────────

sealed class AccEvent {
  final int timestamp;
  final String source; // 'acc' or 'lmu'
  const AccEvent({required this.timestamp, this.source = 'acc'});
}

class AccConnectionStatus extends AccEvent {
  final bool connected;
  final int? connectionId;

  const AccConnectionStatus({
    required super.timestamp, super.source,
    required this.connected,
    this.connectionId,
  });
}

class AccTrackData extends AccEvent {
  final String trackName;
  final int trackMeters;
  final int sectorCount;

  const AccTrackData({
    required super.timestamp, super.source,
    required this.trackName,
    required this.trackMeters,
    required this.sectorCount,
  });
}

class AccSessionInfo extends AccEvent {
  final String sessionType;
  final String phase;
  final int? sessionTimeMs;
  final int? sessionEndTimeMs;
  final int activeCars;
  final double? ambientTemp;
  final double? trackTemp;

  const AccSessionInfo({
    required super.timestamp, super.source,
    required this.sessionType,
    required this.phase,
    this.sessionTimeMs,
    this.sessionEndTimeMs,
    this.activeCars = 0,
    this.ambientTemp,
    this.trackTemp,
  });
}

class AccRealtimeCarUpdate extends AccEvent {
  final int carIndex;
  final String driverName;
  final int position;
  final double splinePosition;
  final int laps;
  final double? gapAhead;
  final double? gapBehind;
  final int? currentLapTimeMs;
  final int? lastLapTimeMs;
  final int? bestLapTimeMs;
  final List<int> lastLapSplits;
  final double speedKmh;
  final int gear;
  final String carLocation;

  const AccRealtimeCarUpdate({
    required super.timestamp, super.source,
    required this.carIndex,
    required this.driverName,
    required this.position,
    required this.splinePosition,
    required this.laps,
    this.gapAhead,
    this.gapBehind,
    this.currentLapTimeMs,
    this.lastLapTimeMs,
    this.bestLapTimeMs,
    this.lastLapSplits = const [],
    this.speedKmh = 0,
    this.gear = 0,
    this.carLocation = 'Track',
  });
}

class AccLapCompleted extends AccEvent {
  final int carIndex;
  final String driverName;
  final int lapNumber;
  final int? laptimeMs;
  final List<int> splits;
  final bool isPersonalBest;
  final int position;
  final double? gapAhead;
  final double? gapBehind;

  const AccLapCompleted({
    required super.timestamp, super.source,
    required this.carIndex,
    required this.driverName,
    required this.lapNumber,
    this.laptimeMs,
    this.splits = const [],
    this.isPersonalBest = false,
    this.position = 0,
    this.gapAhead,
    this.gapBehind,
  });
}

class AccBroadcastingEvent extends AccEvent {
  final String eventType;
  final String? message;
  final int? carIndex;

  const AccBroadcastingEvent({
    required super.timestamp, super.source,
    required this.eventType,
    this.message,
    this.carIndex,
  });
}

class AccLiveTelemetry extends AccEvent {
  final double throttle;    // 0..1
  final double brake;       // 0..1
  final int gear;           // 0=R, 1=N, 2=1st...
  final int rpms;
  final int? maxRpms;
  final double steerAngle;  // radians
  final double speedKmh;
  final double? fuel;
  final double? maxFuel;

  const AccLiveTelemetry({
    required super.timestamp, super.source,
    required this.throttle,
    required this.brake,
    required this.gear,
    required this.rpms,
    this.maxRpms,
    required this.steerAngle,
    required this.speedKmh,
    this.fuel,
    this.maxFuel,
  });

  /// Display-friendly gear label: R / N / 1 / 2 / ...
  String get gearLabel {
    if (gear == 0) return 'R';
    if (gear == 1) return 'N';
    return '${gear - 1}';
  }
}

// ─── WebSocket Service ──────────────────────────────────────────

class AccWebSocketService {
  WebSocketChannel? _channel;
  final _eventController = StreamController<AccEvent>.broadcast();
  final _stateController = StreamController<AccConnectionState>.broadcast();
  AccConnectionState _state = AccConnectionState.disconnected;

  Timer? _reconnectTimer;
  int _reconnectAttempts = 0;
  String? _lastHost;
  int? _lastPort;

  Stream<AccEvent> get events => _eventController.stream;
  Stream<AccConnectionState> get stateStream => _stateController.stream;
  AccConnectionState get state => _state;

  bool _lastSecure = false;

  Future<void> connect(String host, int port, {bool secure = false}) async {
    _lastHost = host;
    _lastPort = port;
    _lastSecure = secure;
    _reconnectAttempts = 0;
    await _doConnect(host, port, secure);
  }

  Future<void> _doConnect(String host, int port, bool secure) async {
    // Close any existing channel before opening a new one (prevents leak when
    // splash auto-connect fires while a stale connection is still around).
    try {
      await _channel?.sink.close();
    } catch (_) {}
    _channel = null;

    _setState(AccConnectionState.connecting);

    try {
      final scheme = secure ? 'wss' : 'ws';
      final uri = Uri.parse('$scheme://$host:$port');
      _channel = WebSocketChannel.connect(uri);

      // Wait for connection to be ready
      await _channel!.ready;

      _setState(AccConnectionState.connected);
      _reconnectAttempts = 0;

      _channel!.stream.listen(
        _onMessage,
        onError: (error) {
          _setState(AccConnectionState.error);
          _scheduleReconnect();
        },
        onDone: () {
          _setState(AccConnectionState.disconnected);
          _scheduleReconnect();
        },
      );
    } catch (e) {
      _setState(AccConnectionState.error);
      _scheduleReconnect();
    }
  }

  void disconnect() {
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _channel?.sink.close();
    _channel = null;
    _setState(AccConnectionState.disconnected);
  }

  void _setState(AccConnectionState newState) {
    _state = newState;
    _stateController.add(newState);
  }

  void _scheduleReconnect() {
    if (_lastHost == null || _lastPort == null) return;

    _reconnectTimer?.cancel();
    _reconnectAttempts++;
    // Exponential backoff: 1s, 2s, 4s, 8s, max 30s
    final delay = Duration(
      seconds: (_reconnectAttempts * 2).clamp(1, 30),
    );

    _reconnectTimer = Timer(delay, () {
      if (_state != AccConnectionState.connected) {
        _doConnect(_lastHost!, _lastPort!, _lastSecure);
      }
    });
  }

  void _onMessage(dynamic raw) {
    try {
      final json = jsonDecode(raw as String) as Map<String, dynamic>;
      final type = json['type'] as String;
      final ts = json['timestamp'] as int? ?? DateTime.now().millisecondsSinceEpoch;
      final source = json['source'] as String? ?? 'acc';
      final data = json['data'] as Map<String, dynamic>? ?? {};

      final event = _parseEvent(type, ts, data, source);
      if (event != null) {
        _eventController.add(event);
      }
    } catch (_) {
      // Skip malformed messages
    }
  }

  AccEvent? _parseEvent(String type, int ts, Map<String, dynamic> d, String source) {
    switch (type) {
      case 'connection_status':
        return AccConnectionStatus(
          timestamp: ts, source: source,
          connected: d['connected'] as bool? ?? false,
          connectionId: d['connectionId'] as int?,
        );

      case 'track_data':
        return AccTrackData(
          timestamp: ts, source: source,
          trackName: d['trackName'] as String? ?? '',
          trackMeters: d['trackMeters'] as int? ?? 0,
          sectorCount: d['sectorCount'] as int? ?? 3,
        );

      case 'session_info':
        return AccSessionInfo(
          timestamp: ts, source: source,
          sessionType: d['sessionType'] as String? ?? 'Unknown',
          phase: d['phase'] as String? ?? 'None',
          sessionTimeMs: d['sessionTimeMs'] as int?,
          sessionEndTimeMs: d['sessionEndTimeMs'] as int?,
          activeCars: d['activeCars'] as int? ?? 0,
          ambientTemp: (d['ambientTemp'] as num?)?.toDouble(),
          trackTemp: (d['trackTemp'] as num?)?.toDouble(),
        );

      case 'realtime_car_update':
        return AccRealtimeCarUpdate(
          timestamp: ts, source: source,
          carIndex: d['carIndex'] as int? ?? 0,
          driverName: d['driverName'] as String? ?? '',
          position: d['position'] as int? ?? 0,
          splinePosition: (d['splinePosition'] as num?)?.toDouble() ?? 0,
          laps: d['laps'] as int? ?? 0,
          gapAhead: (d['gapAhead'] as num?)?.toDouble(),
          gapBehind: (d['gapBehind'] as num?)?.toDouble(),
          currentLapTimeMs: d['currentLap'] != null
              ? (d['currentLap'] as Map<String, dynamic>)['laptimeMs'] as int?
              : null,
          lastLapTimeMs: d['lastLap'] != null
              ? (d['lastLap'] as Map<String, dynamic>)['laptimeMs'] as int?
              : null,
          bestLapTimeMs: d['bestSessionLap'] != null
              ? (d['bestSessionLap'] as Map<String, dynamic>)['laptimeMs'] as int?
              : null,
          lastLapSplits: d['lastLap'] != null
              ? List<int>.from((d['lastLap'] as Map<String, dynamic>)['splits'] ?? [])
              : const [],
          speedKmh: (d['speedKmh'] as num?)?.toDouble() ?? 0,
          gear: d['gear'] as int? ?? 0,
          carLocation: d['carLocation'] as String? ?? 'Track',
        );

      case 'lap_completed':
        return AccLapCompleted(
          timestamp: ts, source: source,
          carIndex: d['carIndex'] as int? ?? 0,
          driverName: d['driverName'] as String? ?? '',
          lapNumber: d['lapNumber'] as int? ?? 0,
          laptimeMs: d['laptimeMs'] as int?,
          splits: List<int>.from(d['splits'] ?? []),
          isPersonalBest: d['isPersonalBest'] as bool? ?? false,
          position: d['position'] as int? ?? 0,
          gapAhead: (d['gapAhead'] as num?)?.toDouble(),
          gapBehind: (d['gapBehind'] as num?)?.toDouble(),
        );

      case 'broadcasting_event':
        return AccBroadcastingEvent(
          timestamp: ts, source: source,
          eventType: d['type'] as String? ?? '',
          message: d['message'] as String?,
          carIndex: d['carIndex'] as int?,
        );

      case 'live_telemetry':
        return AccLiveTelemetry(
          timestamp: ts, source: source,
          throttle: (d['throttle'] as num?)?.toDouble() ?? 0,
          brake: (d['brake'] as num?)?.toDouble() ?? 0,
          gear: d['gear'] as int? ?? 1,
          rpms: d['rpms'] as int? ?? 0,
          maxRpms: d['maxRpms'] as int?,
          steerAngle: (d['steerAngle'] as num?)?.toDouble() ?? 0,
          speedKmh: (d['speedKmh'] as num?)?.toDouble() ?? 0,
          fuel: (d['fuel'] as num?)?.toDouble(),
          maxFuel: (d['maxFuel'] as num?)?.toDouble(),
        );

      default:
        return null;
    }
  }

  void dispose() {
    _reconnectTimer?.cancel();
    disconnect();
    _eventController.close();
    _stateController.close();
  }
}
