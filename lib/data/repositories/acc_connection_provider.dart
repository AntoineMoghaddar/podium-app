import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/acc_websocket_service.dart';

// ─── Connection config ──────────────────────────────────────────

final accHostProvider = StateProvider<String>((ref) => 'localhost');
final accPortProvider = StateProvider<int>((ref) => 8765);

// ─── WebSocket service singleton ────────────────────────────────

final accWebSocketServiceProvider = Provider<AccWebSocketService>((ref) {
  final service = AccWebSocketService();
  ref.onDispose(() => service.dispose());
  return service;
});

// ─── Connection state stream ────────────────────────────────────

final accConnectionStateProvider = StreamProvider<AccConnectionState>((ref) {
  final service = ref.watch(accWebSocketServiceProvider);
  return service.stateStream;
});

// ─── ACC event stream ───────────────────────────────────────────

final accEventsProvider = StreamProvider<AccEvent>((ref) {
  final service = ref.watch(accWebSocketServiceProvider);
  return service.events;
});

// ─── Whether a sim is currently connected ───────────────────────

final isAccConnectedProvider = Provider<bool>((ref) {
  final state = ref.watch(accConnectionStateProvider);
  return state.valueOrNull == AccConnectionState.connected;
});

// ─── Active sim source ('acc', 'lmu', or null) ─────────────────

final activeSimSourceProvider = StateProvider<String?>((ref) => null);
