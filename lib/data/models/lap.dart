class Lap {
  final String id;
  final String sessionId;
  final int lapNumber;
  final int? lapTimeMs;
  final int? sector1Ms;
  final int? sector2Ms;
  final int? sector3Ms;
  final bool isValid;
  final bool isPersonalBest;
  final int? position;
  final double? gapAhead;
  final double? gapBehind;
  final DateTime createdAt;

  Lap({
    required this.id,
    required this.sessionId,
    required this.lapNumber,
    this.lapTimeMs,
    this.sector1Ms,
    this.sector2Ms,
    this.sector3Ms,
    this.isValid = true,
    this.isPersonalBest = false,
    this.position,
    this.gapAhead,
    this.gapBehind,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  factory Lap.fromJson(Map<String, dynamic> json) {
    return Lap(
      id: json['id'] as String,
      sessionId: json['session_id'] as String,
      lapNumber: json['lap_number'] as int,
      lapTimeMs: json['lap_time_ms'] as int?,
      sector1Ms: json['sector1_ms'] as int?,
      sector2Ms: json['sector2_ms'] as int?,
      sector3Ms: json['sector3_ms'] as int?,
      isValid: json['is_valid'] as bool? ?? true,
      isPersonalBest: json['is_personal_best'] as bool? ?? false,
      position: json['position'] as int?,
      gapAhead: (json['gap_ahead'] as num?)?.toDouble(),
      gapBehind: (json['gap_behind'] as num?)?.toDouble(),
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'session_id': sessionId,
      'lap_number': lapNumber,
      'lap_time_ms': lapTimeMs,
      'sector1_ms': sector1Ms,
      'sector2_ms': sector2Ms,
      'sector3_ms': sector3Ms,
      'is_valid': isValid,
      'is_personal_best': isPersonalBest,
      'position': position,
      'gap_ahead': gapAhead,
      'gap_behind': gapBehind,
    };
  }

  String get lapTimeFormatted {
    if (lapTimeMs == null || lapTimeMs! <= 0) return '--:--.---';
    final totalSeconds = lapTimeMs! / 1000.0;
    final m = totalSeconds ~/ 60;
    final s = totalSeconds % 60;
    return '$m:${s.toStringAsFixed(3).padLeft(6, '0')}';
  }
}
