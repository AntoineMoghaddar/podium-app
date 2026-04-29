import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../supabase/supabase_client.dart';
import '../models/models.dart';
import '../mock/demo_data.dart';

/// Current authenticated user (null when signed out)
final authProvider = StateNotifierProvider<AuthNotifier, SystemUser?>((ref) {
  return AuthNotifier();
});

/// Whether user is authenticated
final isAuthenticatedProvider = Provider<bool>((ref) {
  return ref.watch(authProvider) != null;
});

class AuthNotifier extends StateNotifier<SystemUser?> {
  AuthNotifier() : super(null);

  // ─── Sign Up ──────────────────────────────────────────────

  Future<void> signUp(String email, String password, {String? displayName}) async {
    final response = await AppSupabase.auth.signUp(
      email: email,
      password: password,
      data: {
        if (displayName != null && displayName.isNotEmpty)
          'display_name': displayName,
      },
    );

    if (response.user == null) {
      throw Exception('Sign up failed. Please try again.');
    }

    // The trigger creates profile + system rows automatically.
    // Fetch the profile to populate state.
    state = await _fetchProfile(response.user!.id);
  }

  // ─── Sign In ──────────────────────────────────────────────

  Future<void> signIn(String email, String password) async {
    final response = await AppSupabase.auth.signInWithPassword(
      email: email,
      password: password,
    );

    if (response.user == null) {
      throw Exception('Invalid email or password.');
    }

    state = await _fetchProfile(response.user!.id);
  }

  // ─── Restore Session ─────────────────────────────────────

  Future<bool> restoreSession() async {
    try {
      if (!AppSupabase.isInitialized) return false;

      final session = AppSupabase.auth.currentSession;
      if (session == null) return false;

      final user = AppSupabase.auth.currentUser;
      if (user == null) return false;

      state = await _fetchProfile(user.id);
      return true;
    } catch (_) {
      return false;
    }
  }

  // ─── Sign Out ─────────────────────────────────────────────

  Future<void> signOut() async {
    await AppSupabase.auth.signOut();
    state = null;
  }

  // ─── Update Profile ───────────────────────────────────────

  Future<void> updateProfile(SystemUser updated) async {
    // Update profiles table
    await AppSupabase.client.from('profiles').update({
      'display_name': updated.driverName,
      'team_name': updated.teamName,
      'country': updated.country,
      'preferred_car': updated.preferredCar,
      'preferred_track': updated.preferredTrack,
      'driving_level': updated.driverLevel,
    }).eq('id', updated.id);

    // Also update systems table for consistency
    if (updated.systemId.isNotEmpty) {
      await AppSupabase.client.from('systems').update({
        'driver_name': updated.driverName,
        'team_name': updated.teamName,
        'country': updated.country,
        'preferred_car': updated.preferredCar,
        'preferred_track': updated.preferredTrack,
        'driver_level': updated.driverLevel,
      }).eq('id', updated.systemId);
    }

    state = updated;
  }

  // ─── Demo Fallback ────────────────────────────────────────

  void loginDemo() {
    state = DemoData.user;
  }

  // ─── Private: Fetch Profile ───────────────────────────────

  Future<SystemUser> _fetchProfile(String userId) async {
    final profile = await AppSupabase.client
        .from('profiles')
        .select()
        .eq('id', userId)
        .single();

    // Fetch linked system record
    Map<String, dynamic>? system;
    try {
      system = await AppSupabase.client
          .from('systems')
          .select()
          .eq('auth_id', userId)
          .single();
    } catch (_) {
      // System record might not exist yet
    }

    return SystemUser.fromProfile(profile, system);
  }
}
