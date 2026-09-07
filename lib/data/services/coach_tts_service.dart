import 'dart:async';
import 'dart:html' as html;
import 'dart:typed_data';
import 'package:flutter_tts/flutter_tts.dart';
import '../../supabase/supabase_client.dart';
import 'speech_recognition_service.dart';

/// Speaks coaching messages.
///
/// Primary path: OpenAI TTS via Supabase Edge Function (`coach-tts`),
///               played as an HTMLAudioElement on web.
/// Fallback:    flutter_tts (browser SpeechSynthesis).
///
/// If `setSilencer()` was called, the speech recognizer is paused for
/// the duration of audio playback so the coach's voice doesn't trigger
/// the wake word.
class CoachTtsService {
  final FlutterTts _fallbackTts = FlutterTts();
  bool _fallbackReady = false;
  bool _muted = false;
  String _voice = 'coral'; // OpenAI voice id — warm, expressive feminine
  bool _useOpenAi = true;
  SpeechRecognitionService? _silencer;

  // Currently-playing OpenAI audio element. Used to stop on mute / new speak.
  html.AudioElement? _activeAudio;
  String? _activeUrl;

  Future<void> init() async {
    try {
      await _fallbackTts.setSpeechRate(0.55);
      await _fallbackTts.setPitch(1.0);
      await _fallbackTts.setVolume(1.0);
      await _fallbackTts.setLanguage('en-US');
      await _fallbackTts.awaitSpeakCompletion(false);
      _fallbackReady = true;
    } catch (_) {
      _fallbackReady = false;
    }
  }

  bool get muted => _muted;
  set muted(bool v) {
    _muted = v;
    if (v) {
      _stopActive();
      _fallbackTts.stop();
    }
  }

  String get voice => _voice;
  set voice(String v) => _voice = v;

  /// Toggle whether OpenAI TTS is attempted. When false, falls straight
  /// through to browser TTS. Useful for local dev / no-cost mode.
  bool get useOpenAi => _useOpenAi;
  set useOpenAi(bool v) => _useOpenAi = v;

  void setSilencer(SpeechRecognitionService? svc) {
    _silencer = svc;
  }

  Future<void> speak(String text) async {
    final clean = text.trim();
    if (_muted || clean.isEmpty) return;

    final silencer = _silencer;
    silencer?.pauseListening();

    final spoken = _useOpenAi ? await _speakViaOpenAi(clean) : false;
    if (!spoken) {
      _logFallback();
      await _speakViaFallback(clean);
    }

    if (silencer != null) {
      // Estimate playback duration. OpenAI tts-1 ~ 12 chars/sec for English.
      // Browser TTS at rate 0.55 ~ 9 chars/sec. Use 110 ms/char + 600 ms buffer.
      final estimatedMs = (clean.length * 110 + 600).clamp(1500, 20000);
      Future.delayed(Duration(milliseconds: estimatedMs), () {
        silencer.resumeListening();
      });
    }
  }

  Future<void> stop() async {
    _stopActive();
    try {
      await _fallbackTts.stop();
    } catch (_) {}
  }

  // ─── OpenAI path ────────────────────────────────────────────────

  Future<bool> _speakViaOpenAi(String text) async {
    final session = AppSupabase.auth.currentSession;
    if (session == null) {
      _log('skipping OpenAI: no Supabase session');
      return false;
    }
    try {
      final res = await AppSupabase.client.functions.invoke(
        'coach-tts',
        body: {'text': text, 'voice': _voice},
      );
      if (res.status != 200) {
        _log('coach-tts status=${res.status}');
        return false;
      }
      final bytes = _coerceBytes(res.data);
      if (bytes == null || bytes.isEmpty) {
        _log('coach-tts empty audio');
        return false;
      }
      _playBytes(bytes);
      return true;
    } catch (e) {
      _log('coach-tts threw: $e');
      return false;
    }
  }

  Uint8List? _coerceBytes(dynamic data) {
    if (data is Uint8List) return data;
    if (data is List<int>) return Uint8List.fromList(data);
    if (data is ByteBuffer) return data.asUint8List();
    return null;
  }

  void _playBytes(Uint8List bytes) {
    _stopActive();
    final blob = html.Blob([bytes], 'audio/mpeg');
    final url = html.Url.createObjectUrlFromBlob(blob);
    final audio = html.AudioElement(url);
    audio.volume = 1.0;
    audio.play();
    audio.onEnded.listen((_) => _disposeAudio(audio, url));
    audio.onError.listen((e) {
      _log('audio error: $e');
      _disposeAudio(audio, url);
    });
    _activeAudio = audio;
    _activeUrl = url;
  }

  void _disposeAudio(html.AudioElement audio, String url) {
    if (identical(audio, _activeAudio)) {
      _activeAudio = null;
      _activeUrl = null;
    }
    try {
      html.Url.revokeObjectUrl(url);
    } catch (_) {}
  }

  void _stopActive() {
    final audio = _activeAudio;
    final url = _activeUrl;
    if (audio != null) {
      try {
        audio.pause();
      } catch (_) {}
    }
    if (url != null) {
      try {
        html.Url.revokeObjectUrl(url);
      } catch (_) {}
    }
    _activeAudio = null;
    _activeUrl = null;
  }

  // ─── Fallback (browser TTS) ─────────────────────────────────────

  Future<void> _speakViaFallback(String text) async {
    if (!_fallbackReady) return;
    try {
      await _fallbackTts.speak(text);
    } catch (_) {}
  }

  void _log(String m) {
    // ignore: avoid_print
    print('[TTS] $m');
  }

  void _logFallback() {
    _log('falling back to browser TTS');
  }
}
