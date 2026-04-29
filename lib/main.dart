import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'supabase/supabase_client.dart';
import 'app/app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Lock to portrait
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  // Dark status bar
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Color(0xFF0A0A0C),
    systemNavigationBarIconBrightness: Brightness.light,
  ));

  // Optional Supabase init
  const supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://yapvdxpletszjgcoochc.supabase.co',
  );
  const supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InlhcHZkeHBsZXRzempnY29vY2hjIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzU2Mzg3NjUsImV4cCI6MjA5MTIxNDc2NX0.bcSETOFYzgBgWaf1OGWnlcVzFVmNmroPesgZIQqF8Rs',
  );

  try {
    await AppSupabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
  } catch (e) {
    debugPrint('[Pod1um] Supabase init failed — running demo mode: $e');
  }

  runApp(const ProviderScope(child: PodiumApp()));
}
