import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../mock/demo_data.dart';

final achievementProvider = StateNotifierProvider<AchievementNotifier, List<Achievement>>((ref) {
  return AchievementNotifier();
});

final achievementsByCategoryProvider = Provider<Map<String, List<Achievement>>>((ref) {
  final all = ref.watch(achievementProvider);
  final map = <String, List<Achievement>>{};
  for (final a in all) {
    map.putIfAbsent(a.category, () => []).add(a);
  }
  return map;
});

class AchievementNotifier extends StateNotifier<List<Achievement>> {
  AchievementNotifier() : super(DemoData.achievements);

  void unlock(String id) {
    state = state.map((a) => a.id == id ? a.unlock() : a).toList();
  }
}
