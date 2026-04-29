class SystemUser {
  final String id;
  final String email;
  final String systemNumber;
  final String systemId; // systems table id (for v2 FK references)
  final String driverName;
  final String teamName;
  final String country;
  final String preferredCar;
  final String preferredTrack;
  final String driverLevel;
  final DateTime createdAt;

  const SystemUser({
    required this.id,
    this.email = '',
    this.systemNumber = '',
    this.systemId = '',
    this.driverName = '',
    this.teamName = '',
    this.country = '',
    this.preferredCar = 'Ferrari 296 GT3',
    this.preferredTrack = 'Monza',
    this.driverLevel = 'Intermediate',
    required this.createdAt,
  });

  /// Whether the profile has been filled in after sign-up
  bool get isProfileComplete => driverName.isNotEmpty;

  SystemUser copyWith({
    String? email,
    String? systemNumber,
    String? systemId,
    String? driverName,
    String? teamName,
    String? country,
    String? preferredCar,
    String? preferredTrack,
    String? driverLevel,
  }) => SystemUser(
    id: id,
    email: email ?? this.email,
    systemNumber: systemNumber ?? this.systemNumber,
    systemId: systemId ?? this.systemId,
    driverName: driverName ?? this.driverName,
    teamName: teamName ?? this.teamName,
    country: country ?? this.country,
    preferredCar: preferredCar ?? this.preferredCar,
    preferredTrack: preferredTrack ?? this.preferredTrack,
    driverLevel: driverLevel ?? this.driverLevel,
    createdAt: createdAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'system_number': systemNumber,
    'driver_name': driverName,
    'team_name': teamName,
    'country': country,
    'preferred_car': preferredCar,
    'preferred_track': preferredTrack,
    'driver_level': driverLevel,
    'created_at': createdAt.toIso8601String(),
  };

  factory SystemUser.fromJson(Map<String, dynamic> j) => SystemUser(
    id: j['id'] as String,
    systemNumber: j['system_number'] as String? ?? '',
    driverName: j['driver_name'] as String? ?? '',
    teamName: j['team_name'] as String? ?? '',
    country: j['country'] as String? ?? '',
    preferredCar: j['preferred_car'] as String? ?? 'Ferrari 296 GT3',
    preferredTrack: j['preferred_track'] as String? ?? 'Monza',
    driverLevel: j['driver_level'] as String? ?? 'Intermediate',
    createdAt: DateTime.parse(j['created_at'] as String),
  );

  /// Build from profiles + systems Supabase query result
  factory SystemUser.fromProfile(
    Map<String, dynamic> profile,
    Map<String, dynamic>? system,
  ) => SystemUser(
    id: profile['id'] as String,
    email: profile['email'] as String? ?? '',
    systemNumber: system?['system_number'] as String? ?? '',
    systemId: system?['id'] as String? ?? '',
    driverName: profile['display_name'] as String? ?? '',
    teamName: profile['team_name'] as String? ?? '',
    country: profile['country'] as String? ?? '',
    preferredCar: profile['preferred_car'] as String? ?? 'Ferrari 296 GT3',
    preferredTrack: profile['preferred_track'] as String? ?? 'Monza',
    driverLevel: profile['driving_level'] as String? ?? 'Intermediate',
    createdAt: DateTime.tryParse(profile['created_at'] as String? ?? '') ?? DateTime.now(),
  );
}
