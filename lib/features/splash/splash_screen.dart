import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme/app_colors.dart';
import '../../data/repositories/auth_provider.dart';
import '../../data/repositories/acc_connection_provider.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));
    _fade = Tween<double>(begin: 0, end: 1).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeIn));
    _ctrl.forward();
    _checkSession();
  }

  Future<void> _checkSession() async {
    // Auto-connect to bridge when served from it (web only)
    if (kIsWeb) {
      _tryAutoConnectBridge();
    }

    // Show splash for at least 2 seconds
    final minDelay = Future.delayed(const Duration(seconds: 2));
    final restored = await ref.read(authProvider.notifier).restoreSession();
    await minDelay;

    if (!mounted) return;

    if (restored) {
      final user = ref.read(authProvider);
      if (user != null && user.isProfileComplete) {
        context.go('/home');
      } else {
        context.go('/profile-setup');
      }
    } else {
      context.go('/welcome');
    }
  }

  void _tryAutoConnectBridge() {
    try {
      final uri = Uri.base;
      final host = uri.host;
      // If served from the bridge (not GitHub Pages), auto-connect.
      // Match the page's scheme: https → wss on 8766, http → ws on 8765.
      // This avoids mixed-content blocks when the page loads over TLS.
      if (host.isNotEmpty && !host.contains('github.io')) {
        final secure = uri.scheme == 'https';
        final wsPort = secure ? 8766 : 8765;
        ref.read(accHostProvider.notifier).state = host;
        ref.read(accPortProvider.notifier).state = wsPort;
        ref.read(accWebSocketServiceProvider).connect(host, wsPort, secure: secure);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: FadeTransition(
          opacity: _fade,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const RadialGradient(
                    colors: [AppColors.cyan, AppColors.cyanDim],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.cyan.withValues(alpha: 0.25),
                      blurRadius: 30,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: const Icon(Icons.speed_rounded, color: AppColors.background, size: 40),
              ),
              const SizedBox(height: 24),
              const Text(
                'Pod1um',
                style: TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '.ai',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w300,
                  color: AppColors.cyan.withValues(alpha: 0.7),
                  letterSpacing: 4,
                ),
              ),
              const SizedBox(height: 40),
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.cyan,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
