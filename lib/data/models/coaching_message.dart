class CoachingMessage {
  final String id;
  final String sessionId;
  final int? lapNumber;
  final String message;
  final String category;
  final String severity;
  final bool isLive;
  final DateTime createdAt;

  const CoachingMessage({
    required this.id,
    required this.sessionId,
    this.lapNumber,
    required this.message,
    this.category = 'general',
    this.severity = 'info',
    this.isLive = true,
    required this.createdAt,
  });

  factory CoachingMessage.fromJson(Map<String, dynamic> json) {
    return CoachingMessage(
      id: json['id'] as String,
      sessionId: json['session_id'] as String,
      lapNumber: json['lap_number'] as int?,
      message: json['message'] as String,
      category: json['category'] as String? ?? 'general',
      severity: json['severity'] as String? ?? 'info',
      isLive: json['is_live'] as bool? ?? true,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'session_id': sessionId,
      'lap_number': lapNumber,
      'message': message,
      'category': category,
      'severity': severity,
      'is_live': isLive,
    };
  }
}
