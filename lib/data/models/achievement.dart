class Achievement {
  final String id;
  final String title;
  final String description;
  final String category;
  final bool isUnlocked;

  const Achievement({
    required this.id,
    required this.title,
    this.description = '',
    required this.category,
    this.isUnlocked = false,
  });

  Achievement unlock() => Achievement(
    id: id, title: title, description: description,
    category: category, isUnlocked: true,
  );
}
