class CrewMember {
  final String id;
  final String name;
  final String role;
  final String country;
  final String personalityType;
  final String background;
  final String voice;
  final String training;
  final List<String> simTitles;
  final String seriesFocus;
  final int sessionsSupported;
  final List<String> strengths;
  final String badge;
  final DateTime? employmentStart;

  const CrewMember({
    required this.id,
    required this.name,
    required this.role,
    this.country = '',
    this.personalityType = '',
    this.background = '',
    this.voice = '',
    this.training = '',
    this.simTitles = const [],
    this.seriesFocus = '',
    this.sessionsSupported = 0,
    this.strengths = const [],
    this.badge = '',
    this.employmentStart,
  });

  bool get isHired => employmentStart != null;

  CrewMember hire() => CrewMember(
    id: id, name: name, role: role, country: country,
    personalityType: personalityType, background: background,
    voice: voice, training: training, simTitles: simTitles,
    seriesFocus: seriesFocus, sessionsSupported: sessionsSupported,
    strengths: strengths, badge: badge,
    employmentStart: DateTime.now(),
  );
}
