class RaceSession {
  final String id;
  final String trackName;
  final String car;
  final DateTime date;
  final int qualifyingPosition;
  final int finishPosition;
  final int totalLaps;
  final int cleanLaps;
  final double bestLapTime;     // seconds
  final double previousLapTime;
  final double fastestLapTime;
  final bool isDemo;

  const RaceSession({
    required this.id,
    required this.trackName,
    required this.car,
    required this.date,
    this.qualifyingPosition = 0,
    this.finishPosition = 0,
    this.totalLaps = 0,
    this.cleanLaps = 0,
    this.bestLapTime = 0,
    this.previousLapTime = 0,
    this.fastestLapTime = 0,
    this.isDemo = true,
  });

  String formatLapTime(double seconds) {
    if (seconds <= 0) return '--:--.---';
    final m = (seconds ~/ 60);
    final s = seconds % 60;
    return '$m:${s.toStringAsFixed(3).padLeft(6, '0')}';
  }

  String get bestLapFormatted => formatLapTime(bestLapTime);
  String get previousLapFormatted => formatLapTime(previousLapTime);
  String get fastestLapFormatted => formatLapTime(fastestLapTime);
}
