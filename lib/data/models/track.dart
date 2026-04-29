class Track {
  final String id;
  final String name;
  final String country;
  final double lengthKm;
  final int turns;
  final int dataLoggedCount;

  const Track({
    required this.id,
    required this.name,
    required this.country,
    required this.lengthKm,
    required this.turns,
    this.dataLoggedCount = 0,
  });
}
