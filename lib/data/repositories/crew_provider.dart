import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../mock/demo_data.dart';

/// All crew candidates available for hiring
final crewCandidatesProvider = Provider<List<CrewMember>>((ref) {
  return DemoData.crewCandidates;
});

/// Hired team members (subset of candidates with employment date)
final hiredCrewProvider = StateNotifierProvider<HiredCrewNotifier, List<CrewMember>>((ref) {
  return HiredCrewNotifier();
});

/// All 5 crew slot roles and their fill status
final crewSlotsProvider = Provider<List<CrewSlot>>((ref) {
  final hired = ref.watch(hiredCrewProvider);
  const roles = ['Race Engineer', 'Strategist', 'Performance Analyst', 'Spotter', 'Driver Coach'];
  return roles.map((role) {
    final member = hired.where((m) => m.role == role).firstOrNull;
    return CrewSlot(role: role, member: member);
  }).toList();
});

class HiredCrewNotifier extends StateNotifier<List<CrewMember>> {
  HiredCrewNotifier() : super([]);

  void hire(CrewMember candidate) {
    if (state.any((m) => m.role == candidate.role)) return;
    state = [...state, candidate.hire()];
  }

  void fire(String memberId) {
    state = state.where((m) => m.id != memberId).toList();
  }
}

class CrewSlot {
  final String role;
  final CrewMember? member;
  const CrewSlot({required this.role, this.member});
  bool get isFilled => member != null;
}
