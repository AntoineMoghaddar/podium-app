import 'dart:async';
import '../../supabase/supabase_client.dart';

/// Calls the `coach-chat` Supabase Edge Function which proxies to Claude.
/// Sends a single user message + a snapshot of live race context. Returns
/// the spoken-style reply text. Throws on transport / auth / API errors.
class CoachChatService {
  Future<String> ask({
    required String message,
    Map<String, dynamic>? context,
  }) async {
    final res = await AppSupabase.client.functions.invoke(
      'coach-chat',
      body: {
        'message': message,
        if (context != null) 'context': context,
      },
    );
    if (res.status >= 400) {
      throw CoachChatException('Edge function failed (${res.status})');
    }
    final data = res.data;
    if (data is Map<String, dynamic>) {
      final reply = data['response'];
      if (reply is String && reply.trim().isNotEmpty) return reply.trim();
      final err = data['error'];
      if (err is String) throw CoachChatException(err);
    }
    throw const CoachChatException('Empty reply from coach');
  }
}

class CoachChatException implements Exception {
  final String message;
  const CoachChatException(this.message);

  @override
  String toString() => 'CoachChatException: $message';
}
