import 'dart:async';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Continuous speech recognition with wake-word detection.
///
/// Single-session design: we keep one continuous SpeechToText listen
/// session running. Wake detection and capture all happen by inspecting
/// transcripts. The browser auto-stops sessions periodically; we restart
/// transparently. This avoids stop/restart race conditions that broke
/// the earlier two-session design.
///
/// State machine:
///   - waiting for wake → onResult scans for wake phrase
///   - wake found → flip _capturing=true, fire onWake/onState('capture')
///   - finalResult after capture → extract text after wake phrase →
///     fire onUtterance
class SpeechRecognitionService {
  final SpeechToText _stt = SpeechToText();
  bool _initialized = false;
  bool _enabled = false;
  bool _capturing = false;
  bool _disposed = false;
  bool _starting = false;
  int _pauseCount = 0; // suppresses listening while >0 (TTS speaking, etc.)
  Timer? _captureSilenceTimer;
  String _capturePartial = '';
  static const _captureSilence = Duration(milliseconds: 1800);

  // Wake phrase MUST be prefixed with "hey" — otherwise game audio,
  // commentary, or coach replies that mention "podium" trigger false wakes.
  static const _wakePhrases = <String>[
    'hey podium',
    'hey pod ium',
    'hey pod 1 um',
    'hey pod1um',
    'hey pod ium',
    'hey pod',
  ];

  /// Captures the timestamp wake fired so we can ignore noise from before it.
  int _wakeAtMs = 0;

  void Function()? onWake;
  void Function(String text)? onUtterance;
  void Function(String state)? onState;
  void Function(String message)? onError;
  void Function(String message)? onDebug;

  Future<bool> initialize() async {
    if (_initialized) return true;
    try {
      _initialized = await _stt.initialize(
        onStatus: _onStatus,
        onError: (e) {
          _log('stt error: ${e.errorMsg} (permanent=${e.permanent})');
          onError?.call(e.errorMsg);
          // Browser fires no-match / no-speech routinely. Just restart.
          if (_enabled) _scheduleRestart();
        },
        debugLogging: true,
      );
      _log('stt initialize → $_initialized');
    } catch (e) {
      _log('stt initialize threw: $e');
      _initialized = false;
    }
    return _initialized;
  }

  bool get isAvailable => _initialized;
  bool get isListening => _stt.isListening;

  /// Switches the wake-word listener on.
  Future<void> start() async {
    if (!_initialized) {
      final ok = await initialize();
      if (!ok) return;
    }
    _enabled = true;
    _capturing = false;
    onState?.call('wake');
    await _listen(forCapture: false);
  }

  /// Skip wake step, capture an utterance immediately.
  Future<void> triggerImmediate() async {
    if (!_initialized) {
      final ok = await initialize();
      if (!ok) return;
    }
    _enabled = true;
    _capturing = true;
    _wakeAtMs = DateTime.now().millisecondsSinceEpoch;
    onState?.call('capture');
    if (_stt.isListening) {
      try {
        await _stt.stop();
      } catch (_) {}
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    await _listen(forCapture: true);
  }

  Future<void> stop() async {
    _enabled = false;
    _capturing = false;
    _captureSilenceTimer?.cancel();
    try {
      await _stt.stop();
    } catch (_) {}
    onState?.call('idle');
  }

  void dispose() {
    _disposed = true;
    _enabled = false;
    _captureSilenceTimer?.cancel();
    try {
      _stt.cancel();
    } catch (_) {}
  }

  /// Resume wake-word listening after the orchestrator finished a turn.
  Future<void> resumeWakeListening() async {
    if (!_enabled || _disposed) return;
    _capturing = false;
    onState?.call('wake');
    if (_pauseCount > 0) return; // TTS still speaking; will resume when paused-count hits 0
    if (_stt.isListening) {
      try {
        await _stt.stop();
      } catch (_) {}
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    await _listen(forCapture: false);
  }

  /// Suspend recognition (the coach is about to speak — don't pick it up).
  /// Refcounted so overlapping pauses behave correctly.
  Future<void> pauseListening() async {
    _pauseCount++;
    _log('pause (count=$_pauseCount)');
    if (_stt.isListening) {
      try {
        await _stt.stop();
      } catch (_) {}
    }
    _captureSilenceTimer?.cancel();
  }

  /// Counterpart to [pauseListening]. When the count returns to 0,
  /// resume the listener in whatever mode we were in.
  Future<void> resumeListening() async {
    _pauseCount = (_pauseCount - 1).clamp(0, 100);
    _log('resume (count=$_pauseCount)');
    if (_pauseCount > 0) return;
    if (!_enabled || _disposed) return;
    if (!_stt.isListening) {
      await _listen(forCapture: _capturing);
    }
  }

  Future<void> _listen({required bool forCapture}) async {
    if (_disposed || !_enabled || _starting) return;
    _starting = true;
    try {
      await _stt.listen(
        onResult: _onResult,
        // Long sessions; we don't rely on listenFor to bound capture.
        listenFor: const Duration(minutes: 5),
        pauseFor: forCapture
            ? const Duration(seconds: 2)
            : const Duration(seconds: 4),
        listenOptions: SpeechListenOptions(
          partialResults: true,
          listenMode: ListenMode.dictation,
          cancelOnError: false,
        ),
      );
      _log('listen() started (capture=$forCapture)');
    } catch (e) {
      _log('listen() threw: $e');
      _scheduleRestart();
    } finally {
      _starting = false;
    }
  }

  void _onStatus(String status) {
    _log('status → $status (capturing=$_capturing, enabled=$_enabled, paused=${_pauseCount > 0})');
    if (_pauseCount > 0) return;
    if ((status == 'done' || status == 'notListening') && _enabled) {
      // Browser auto-stopped (silence/timeout). If we were mid-capture and
      // got nothing, fall back to wake mode. Otherwise resume same mode.
      if (_capturing) {
        _capturing = false;
        onState?.call('wake');
      }
      _scheduleRestart();
    }
  }

  void _scheduleRestart() {
    if (!_enabled || _disposed) return;
    Future.delayed(const Duration(milliseconds: 350), () {
      if (_enabled && !_disposed && !_stt.isListening) {
        _listen(forCapture: _capturing);
      }
    });
  }

  void _onResult(SpeechRecognitionResult r) {
    final text = r.recognizedWords.trim();
    if (text.isEmpty) return;

    _log('result (final=${r.finalResult}, capturing=$_capturing): "$text"');

    if (_capturing) {
      // We're after a wake. Browser's finalResult on web is unreliable
      // (engine noise / continuous chatter never lets the session settle).
      // Treat partials as the rolling transcript; if no new partial arrives
      // within _captureSilence, fire the question.
      _capturePartial = _stripWakePhrase(text);
      _captureSilenceTimer?.cancel();
      _captureSilenceTimer = Timer(_captureSilence, _finalizeCapture);

      if (r.finalResult) {
        _finalizeCapture();
      }
      return;
    }

    // Wake phase: scan partials for the wake phrase.
    final lower = text.toLowerCase();
    for (final phrase in _wakePhrases) {
      if (lower.contains(phrase)) {
        _capturing = true;
        _wakeAtMs = DateTime.now().millisecondsSinceEpoch;
        onState?.call('capture');
        onWake?.call();
        _log('wake detected on phrase "$phrase"');
        // If the same transcript has text after the wake phrase, treat
        // that as the question now (user said "podium what's my lap").
        final after = _afterWake(text, lower);
        if (r.finalResult && after.isNotEmpty) {
          _capturing = false;
          onUtterance?.call(after);
        }
        // Otherwise: stay in the same session; the next finalResult will
        // include the full sentence and we'll strip the wake phrase.
        return;
      }
    }
  }

  void _finalizeCapture() {
    if (!_capturing) return;
    _captureSilenceTimer?.cancel();
    _captureSilenceTimer = null;
    final question = _capturePartial.trim();
    _capturePartial = '';
    _capturing = false;
    _log('finalize capture → "$question"');
    if (question.isEmpty) {
      onState?.call('wake');
      _scheduleRestart();
    } else {
      onUtterance?.call(question);
    }
  }

  String _stripWakePhrase(String text) {
    final lower = text.toLowerCase();
    for (final phrase in _wakePhrases) {
      final idx = lower.lastIndexOf(phrase);
      if (idx >= 0) {
        return text.substring(idx + phrase.length).trim();
      }
    }
    return text;
  }

  String _afterWake(String text, String lower) {
    for (final phrase in _wakePhrases) {
      final idx = lower.indexOf(phrase);
      if (idx >= 0) {
        return text.substring(idx + phrase.length).trim();
      }
    }
    return '';
  }

  void _log(String m) {
    // Always print, even in release web — voice chat is hard to debug
    // without these breadcrumbs and they don't pollute hot paths.
    // ignore: avoid_print
    print('[Speech] $m');
    onDebug?.call(m);
  }
}
