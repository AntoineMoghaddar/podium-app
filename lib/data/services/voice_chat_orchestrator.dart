import 'dart:async';
import 'coach_chat_service.dart';
import 'coach_tts_service.dart';
import 'speech_recognition_service.dart';

/// Coordinates: speech recognition → coach chat → TTS.
///
/// Holds the user-visible state (which the UI subscribes to) and exposes
/// `enable()` / `disable()` / `tapToTalk()`. The `contextProvider` callback
/// is invoked at the moment we're about to send to the coach so the
/// snapshot is fresh.
enum VoiceChatState {
  idle,        // off
  wake,        // listening for wake phrase
  capture,     // capturing the question
  thinking,    // waiting on Claude
  speaking,    // TTS is playing the reply
  error,       // recoverable error; user can retry
}

class VoiceChatOrchestrator {
  final SpeechRecognitionService _speech;
  final CoachChatService _chat;
  final CoachTtsService _tts;
  final Map<String, dynamic> Function() contextProvider;

  void Function(VoiceChatState state)? onStateChange;
  void Function(String message)? onError;
  void Function(String userText)? onUserSaid;
  void Function(String coachText)? onCoachReply;

  VoiceChatState _state = VoiceChatState.idle;
  VoiceChatState get state => _state;

  VoiceChatOrchestrator({
    required SpeechRecognitionService speech,
    required CoachChatService chat,
    required CoachTtsService tts,
    required this.contextProvider,
  })  : _speech = speech,
        _chat = chat,
        _tts = tts {
    _speech.onWake = () => _setState(VoiceChatState.capture);
    _speech.onUtterance = _handleUtterance;
    _speech.onError = (msg) => onError?.call(msg);
  }

  Future<bool> enable() async {
    final ok = await _speech.initialize();
    if (!ok) {
      _setState(VoiceChatState.error);
      onError?.call('Speech recognition not available in this browser.');
      return false;
    }
    await _speech.start();
    _setState(VoiceChatState.wake);
    return true;
  }

  Future<void> disable() async {
    await _speech.stop();
    await _tts.stop();
    _setState(VoiceChatState.idle);
  }

  /// Tap-to-talk: skip wake step, capture immediately.
  Future<void> tapToTalk() async {
    final ok = await _speech.initialize();
    if (!ok) {
      onError?.call('Speech recognition not available in this browser.');
      return;
    }
    await _tts.stop();
    await _speech.triggerImmediate();
    _setState(VoiceChatState.capture);
  }

  Future<void> _handleUtterance(String text) async {
    if (text.trim().isEmpty) {
      await _speech.resumeWakeListening();
      _setState(VoiceChatState.wake);
      return;
    }
    onUserSaid?.call(text);
    _setState(VoiceChatState.thinking);

    String reply;
    try {
      reply = await _chat.ask(message: text, context: contextProvider());
    } catch (e) {
      onError?.call(e.toString());
      _setState(VoiceChatState.error);
      // Bounce back to wake listening so the user can try again.
      await _speech.resumeWakeListening();
      _setState(VoiceChatState.wake);
      return;
    }

    onCoachReply?.call(reply);
    _setState(VoiceChatState.speaking);
    await _tts.speak(reply);

    // Resume wake listening once we've handed off to TTS. (We don't await
    // TTS completion because flutter_tts's web completion handler is
    // unreliable; the browser queues the audio and we move on.)
    await Future<void>.delayed(const Duration(milliseconds: 400));
    await _speech.resumeWakeListening();
    _setState(VoiceChatState.wake);
  }

  void _setState(VoiceChatState s) {
    _state = s;
    onStateChange?.call(s);
  }

  void dispose() {
    _speech.dispose();
  }
}
