import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/coach_chat_service.dart';
import '../services/coach_tts_service.dart';
import '../services/coaching_engine.dart';
import '../services/speech_recognition_service.dart';
import '../services/voice_chat_orchestrator.dart';
import 'acc_connection_provider.dart';
import 'auth_provider.dart';
import 'live_race_provider.dart';

const _kCoachMutedPrefsKey = 'coach_muted';

// ─── TTS service singleton ──────────────────────────────────────
final coachTtsServiceProvider = Provider<CoachTtsService>((ref) {
  final svc = CoachTtsService();
  unawaited(svc.init());
  // Wire the speech recognizer so TTS auto-pauses listening while it
  // talks. Without this, the coach's own voice triggers wake-word.
  svc.setSilencer(ref.watch(speechRecognitionServiceProvider));
  ref.onDispose(svc.stop);
  return svc;
});

// ─── Coach mute state (persisted) ───────────────────────────────
class CoachMutedNotifier extends StateNotifier<bool> {
  CoachMutedNotifier(this._tts) : super(false) {
    _load();
  }
  final CoachTtsService _tts;

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final muted = prefs.getBool(_kCoachMutedPrefsKey) ?? false;
      state = muted;
      _tts.muted = muted;
    } catch (_) {
      // ignore — default to unmuted
    }
  }

  Future<void> toggle() async {
    state = !state;
    _tts.muted = state;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kCoachMutedPrefsKey, state);
    } catch (_) {}
  }
}

final coachMutedProvider =
    StateNotifierProvider<CoachMutedNotifier, bool>((ref) {
  final tts = ref.watch(coachTtsServiceProvider);
  return CoachMutedNotifier(tts);
});

// ─── Coaching engine — runs globally so the coach hears every event,
//     even while the user is on screens other than /race/live. ────
final coachingEngineProvider = Provider<CoachingEngine>((ref) {
  final wsService = ref.watch(accWebSocketServiceProvider);
  final tts = ref.watch(coachTtsServiceProvider);

  final engine = CoachingEngine(
    events: wsService.events,
    driverFirstName: _firstName(ref.watch(authProvider)?.driverName),
    onMessage: (msg) {
      // Push to the live messages provider so the UI banner updates.
      ref.read(liveCoachingMessagesProvider.notifier).addMessage(msg);
      // Speak it (will no-op if muted).
      unawaited(tts.speak(msg.message));
    },
  );

  ref.onDispose(engine.dispose);
  return engine;
});

// ─── Voice chat (Phase 3) ───────────────────────────────────────

final coachChatServiceProvider = Provider<CoachChatService>((ref) {
  return CoachChatService();
});

final speechRecognitionServiceProvider =
    Provider<SpeechRecognitionService>((ref) {
  final svc = SpeechRecognitionService();
  ref.onDispose(svc.dispose);
  return svc;
});

class VoiceChatStateNotifier extends StateNotifier<VoiceChatState> {
  final VoiceChatOrchestrator orchestrator;
  VoiceChatStateNotifier(this.orchestrator) : super(VoiceChatState.idle) {
    orchestrator.onStateChange = (s) => state = s;
  }

  Future<bool> enable() => orchestrator.enable();
  Future<void> disable() => orchestrator.disable();
  Future<void> tapToTalk() => orchestrator.tapToTalk();
}

class VoiceChatTranscript {
  final String? userSaid;
  final String? coachReply;
  final String? error;
  const VoiceChatTranscript({this.userSaid, this.coachReply, this.error});
}

final voiceChatTranscriptProvider =
    StateProvider<VoiceChatTranscript>((ref) => const VoiceChatTranscript());

final voiceChatOrchestratorProvider = Provider<VoiceChatOrchestrator>((ref) {
  final speech = ref.watch(speechRecognitionServiceProvider);
  final chat = ref.watch(coachChatServiceProvider);
  final tts = ref.watch(coachTtsServiceProvider);

  final orchestrator = VoiceChatOrchestrator(
    speech: speech,
    chat: chat,
    tts: tts,
    contextProvider: () => _buildRaceContext(ref),
  );
  orchestrator.onUserSaid = (text) {
    ref.read(voiceChatTranscriptProvider.notifier).state =
        VoiceChatTranscript(userSaid: text);
  };
  orchestrator.onCoachReply = (text) {
    final t = ref.read(voiceChatTranscriptProvider);
    ref.read(voiceChatTranscriptProvider.notifier).state =
        VoiceChatTranscript(userSaid: t.userSaid, coachReply: text);
  };
  orchestrator.onError = (msg) {
    ref.read(voiceChatTranscriptProvider.notifier).state =
        VoiceChatTranscript(error: msg);
  };
  ref.onDispose(orchestrator.dispose);
  return orchestrator;
});

final voiceChatStateProvider =
    StateNotifierProvider<VoiceChatStateNotifier, VoiceChatState>((ref) {
  final orchestrator = ref.watch(voiceChatOrchestratorProvider);
  return VoiceChatStateNotifier(orchestrator);
});

Map<String, dynamic> _buildRaceContext(Ref ref) {
  final live = ref.read(liveRaceStateProvider);
  final sim = ref.read(activeSimSourceProvider);
  final driver = _firstName(ref.read(authProvider)?.driverName);
  return {
    if (driver != null) 'driver': driver,
    if (sim != null) 'sim': sim,
    if (live.trackName.isNotEmpty) 'track': live.trackName,
    if (live.sessionType.isNotEmpty) 'sessionType': live.sessionType,
    if (live.lapCount > 0) 'lap': live.lapCount,
    if (live.totalLaps > 0) 'totalLaps': live.totalLaps,
    if (live.position > 0) 'position': live.position,
    if (live.lastLapTimeMs != null) 'lastLapMs': live.lastLapTimeMs,
    if (live.bestLapTimeMs != null) 'bestLapMs': live.bestLapTimeMs,
    if (live.gapAhead != null) 'gapAhead': live.gapAhead,
    if (live.gapBehind != null) 'gapBehind': live.gapBehind,
  };
}

// Use only the first word — "Antoine Moghaddar" → "Antoine". The TTS coach
// addresses the driver by first name, which feels right for a friendly
// engineer; full name would be stiff.
String? _firstName(String? raw) {
  if (raw == null) return null;
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;
  final first = trimmed.split(RegExp(r'\s+')).first;
  return first.isEmpty ? null : first;
}
