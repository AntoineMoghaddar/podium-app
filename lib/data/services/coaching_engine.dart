import 'dart:async';
import 'package:uuid/uuid.dart';
import '../models/coaching_message.dart';
import 'acc_websocket_service.dart';

/// Watches the AccEvent stream and produces rule-based coaching messages.
/// Phase 1 — no LLM, no audio. Just deterministic feedback on common patterns.
class CoachingEngine {
  final Stream<AccEvent> events;
  final void Function(CoachingMessage) onMessage;
  final String? driverFirstName;

  StreamSubscription<AccEvent>? _sub;
  Timer? _tipTimer;
  final _uuid = const Uuid();

  // ─── Throttle / dedupe ──────────────────────────────────────────
  static const _minGapBetweenMessages = Duration(seconds: 7);
  static const _quietBeforeTip = Duration(seconds: 50);
  DateTime _lastEmittedAt = DateTime(2000);

  // ─── Session state ──────────────────────────────────────────────
  String _trackName = '';
  bool _greetedTrack = false;
  bool _greetedSession = false;
  int? _bestLapMs;
  String _lastCarLocation = 'None';
  String _lastSessionPhase = '';

  // ─── Latest snapshots (used for context-aware periodic tips) ────
  AccRealtimeCarUpdate? _lastCarUpdate;
  AccLiveTelemetry? _lastTelemetry;
  AccSessionInfo? _lastSession;
  int _tipIndex = 0;

  CoachingEngine({
    required this.events,
    required this.onMessage,
    this.driverFirstName,
  }) {
    _sub = events.listen(_onEvent);
    // Periodic context-aware tips so the coach isn't silent for long
    // stretches of consistent driving. Suppressed when other events
    // have spoken recently.
    _tipTimer = Timer.periodic(const Duration(seconds: 25), (_) => _maybeEmitTip());
  }

  void dispose() {
    _sub?.cancel();
    _tipTimer?.cancel();
  }

  void _onEvent(AccEvent event) {
    switch (event) {
      case AccTrackData():
        if (event.trackName.isNotEmpty && event.trackName != _trackName) {
          _trackName = event.trackName;
          if (!_greetedTrack) {
            _greetedTrack = true;
            _emit(
              "Driving on ${_prettyTrack(event.trackName)}${_addr()}. Let's find some pace.",
              category: 'racing_line',
              severity: 'info',
            );
          }
        }
      case AccSessionInfo():
        _lastSession = event;
        _onSession(event);
      case AccLapCompleted():
        _onLap(event);
      case AccRealtimeCarUpdate():
        _lastCarUpdate = event;
        _onCarUpdate(event);
      case AccConnectionStatus():
        if (!event.connected) _resetSessionState();
      case AccBroadcastingEvent():
        _onBroadcastingEvent(event);
      case AccLiveTelemetry():
        _lastTelemetry = event;
    }
  }

  // ─── Periodic context-aware tip ─────────────────────────────────
  void _maybeEmitTip() {
    final phase = _lastSession?.phase;
    if (phase != 'Session') return;
    final now = DateTime.now();
    if (now.difference(_lastEmittedAt) < _quietBeforeTip) return;

    final tip = _selectTip();
    if (tip != null) {
      _emit(tip, category: 'racing_line', severity: 'info');
    }
  }

  String? _selectTip() {
    final tips = <String>[];
    final car = _lastCarUpdate;
    final track = _trackName;
    final session = _lastSession;

    if (car != null && car.position > 0 && car.laps > 0) {
      tips.add("P${car.position} on lap ${car.laps}. Keep this rhythm.");
    }
    if (car != null && car.gapAhead != null && car.gapAhead!.abs() < 1.5) {
      tips.add("Closing on the car ahead. Save the move for a clean spot.");
    }
    if (car != null && car.gapBehind != null && car.gapBehind!.abs() < 1.0) {
      tips.add("Pressure from behind — defend the inside line.");
    }
    if (track.isNotEmpty) {
      tips.add("Brake later but smoother — that's where the lap time hides.");
      tips.add("Eyes up. Look two corners ahead.");
    }
    if (session != null && session.sessionType == 'Race' && car != null && car.laps >= 5) {
      tips.add("Mid-stint. Manage tires; the last laps need them.");
    }
    if (_lastTelemetry != null) {
      tips.add("Trust the front end on entry. Commit to the apex.");
    }

    // Always-available filler so the coach is never silent.
    tips.addAll(const [
      "Smooth inputs. Aggressive hands cost lap time.",
      "Find your minimum corner speed — that's the real lap time.",
      "Consistency first, pace second.",
      "Settle the car before throttle. Don't fight the rear.",
    ]);

    if (tips.isEmpty) return null;
    final pick = tips[_tipIndex % tips.length];
    _tipIndex++;
    return pick;
  }

  void _onSession(AccSessionInfo info) {
    if (info.phase != _lastSessionPhase) {
      _lastSessionPhase = info.phase;
      if (!_greetedSession && info.phase == 'Session') {
        _greetedSession = true;
        final intro = info.sessionType == 'Race'
            ? "Race is live${_addr()}. Smooth inputs and protect the tires early."
            : info.sessionType == 'Qualifying' || info.sessionType == 'Superpole'
                ? "Qualifying${_addr()}. Build into a clean lap — don't burn tires on the first push."
                : "Practice session started${_addr()}. Focus on consistency first, then chase the time.";
        _emit(intro, category: 'strategy', severity: 'info');
      }
    }
  }

  void _onLap(AccLapCompleted lap) {
    final ms = lap.laptimeMs;
    if (ms == null || ms <= 0) return;

    if (_bestLapMs == null) {
      _bestLapMs = ms;
      _emit(
        "First clean lap in: ${_fmtLap(ms)}. That's the benchmark.",
        category: 'racing_line',
        severity: 'info',
      );
      return;
    }

    if (ms < _bestLapMs!) {
      final improvement = _bestLapMs! - ms;
      _bestLapMs = ms;
      if (improvement >= 200) {
        _emit(
          "Personal best${_addr()} — ${_fmtLap(ms)}. ${(improvement / 1000).toStringAsFixed(2)} seconds faster.",
          category: 'racing_line',
          severity: 'positive',
          forceEmit: true,
        );
      } else {
        _emit(
          "Personal best — ${_fmtLap(ms)}.",
          category: 'racing_line',
          severity: 'positive',
          forceEmit: true,
        );
      }
    } else {
      final off = ms - _bestLapMs!;
      if (off >= 1500) {
        _emit(
          "Lap ${lap.lapNumber} was ${(off / 1000).toStringAsFixed(1)} seconds off your best. Reset and rebuild.",
          category: 'racing_line',
          severity: 'warning',
        );
      } else if (off >= 500) {
        _emit(
          "Close to your best — ${(off / 1000).toStringAsFixed(2)}s off. Tighten the slow corners.",
          category: 'racing_line',
          severity: 'info',
        );
      }
    }
  }

  void _onCarUpdate(AccRealtimeCarUpdate u) {
    if (u.carLocation == _lastCarLocation) return;
    final prev = _lastCarLocation;
    _lastCarLocation = u.carLocation;

    if (u.carLocation == 'Pitlane' && prev != 'PitEntry') {
      _emit("In the pit lane. Take a breath, plan the out lap.",
          category: 'strategy', severity: 'info');
    } else if (u.carLocation == 'Track' &&
        (prev == 'Pitlane' || prev == 'PitExit')) {
      _emit("Out of the pits. Build heat into the tires before pushing.",
          category: 'strategy', severity: 'info');
    }
  }

  void _onBroadcastingEvent(AccBroadcastingEvent e) {
    switch (e.eventType) {
      case 'BestSessionLap':
        _emit("New session-best out there. Time to respond.",
            category: 'strategy', severity: 'info');
      case 'Accident':
        _emit("Incident on track — eyes up.", category: 'strategy', severity: 'warning');
      case 'GreenFlag':
        _emit("Green flag — go${_addr()}!", category: 'strategy', severity: 'positive', forceEmit: true);
      default:
        break;
    }
  }

  // ─── Helpers ────────────────────────────────────────────────────
  void _resetSessionState() {
    _trackName = '';
    _greetedTrack = false;
    _greetedSession = false;
    _bestLapMs = null;
    _lastCarLocation = 'None';
    _lastSessionPhase = '';
  }

  void _emit(
    String text, {
    required String category,
    required String severity,
    bool forceEmit = false,
  }) {
    final now = DateTime.now();
    if (!forceEmit && now.difference(_lastEmittedAt) < _minGapBetweenMessages) {
      return;
    }
    _lastEmittedAt = now;
    onMessage(CoachingMessage(
      id: _uuid.v4(),
      sessionId: '',
      lapNumber: null,
      message: text,
      category: category,
      severity: severity,
      isLive: true,
      createdAt: now,
    ));
  }

  // Returns ", <FirstName>" when set, else "". Used inline to humanize
  // specific high-value moments (greeting, race start, big PB, green flag)
  // without sprinkling the name into every templated line.
  String _addr() {
    final n = driverFirstName?.trim();
    return (n == null || n.isEmpty) ? '' : ', $n';
  }

  String _fmtLap(int ms) {
    final m = ms ~/ 60000;
    final s = (ms % 60000) / 1000.0;
    return '$m:${s.toStringAsFixed(3).padLeft(6, '0')}';
  }

  String _prettyTrack(String raw) {
    // ACC track names come as ids like "spa", "monza", "barcelona" or proper names.
    // Capitalize first letter of each word for the spoken/displayed version.
    return raw
        .split(RegExp(r'[_\s-]'))
        .where((s) => s.isNotEmpty)
        .map((s) => s[0].toUpperCase() + s.substring(1))
        .join(' ');
  }
}
