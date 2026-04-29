class TelemetryPoint {
  final double distance;    // 0.0 - 1.0 (track progress)
  final double speed;       // km/h
  final double braking;     // 0-100%
  final double throttle;    // 0-100%
  final double diffToRef;   // seconds (+/-)
  final int gear;

  const TelemetryPoint({
    required this.distance,
    required this.speed,
    required this.braking,
    required this.throttle,
    required this.diffToRef,
    required this.gear,
  });
}

class TelemetrySession {
  final String id;
  final String trackName;
  final String car;
  final DateTime date;
  final int lapCount;
  final double bestLapTime;
  final List<TelemetryPoint> userTrace;
  final List<TelemetryPoint> referenceTrace;

  const TelemetrySession({
    required this.id,
    required this.trackName,
    required this.car,
    required this.date,
    this.lapCount = 0,
    this.bestLapTime = 0,
    this.userTrace = const [],
    this.referenceTrace = const [],
  });

  String get bestLapFormatted {
    if (bestLapTime <= 0) return '--:--.---';
    final m = (bestLapTime ~/ 60);
    final s = bestLapTime % 60;
    return '$m:${s.toStringAsFixed(3).padLeft(6, '0')}';
  }

  String get dateFormatted {
    final d = date;
    return '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year} '
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }
}
