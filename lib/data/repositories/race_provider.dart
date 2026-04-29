import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../mock/demo_data.dart';

enum RacePhase { idle, trackSelect, qualifying, racing, finished }

final racePhaseProvider = StateProvider<RacePhase>((ref) => RacePhase.idle);
final selectedTrackProvider = StateProvider<Track?>((ref) => null);
final currentRaceSessionProvider = StateProvider<RaceSession?>((ref) => null);

final raceSessionsProvider = Provider<List<RaceSession>>((ref) {
  return DemoData.raceSessions;
});

final tracksProvider = Provider<List<Track>>((ref) {
  return DemoData.tracks;
});
