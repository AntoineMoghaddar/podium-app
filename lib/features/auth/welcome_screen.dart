import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme/app_colors.dart';
import '../../core/widgets/widgets.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Background gradient
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.cyanDim.withValues(alpha: 0.15),
                  AppColors.background,
                  AppColors.background,
                ],
                stops: const [0.0, 0.4, 1.0],
              ),
            ),
          ),

          // Character silhouette
          Positioned(
            top: h * 0.08,
            left: 0,
            right: 0,
            child: Icon(
              Icons.person_outline,
              size: h * 0.35,
              color: AppColors.surfaceLight.withValues(alpha: 0.3),
            ),
          ),

          // Content
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                children: [
                  const Spacer(),
                  const Text(
                    'Pod1um',
                    style: TextStyle(
                      fontSize: 42,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      letterSpacing: 2,
                    ),
                  ),
                  Text(
                    '.ai',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w300,
                      color: AppColors.cyan.withValues(alpha: 0.7),
                      letterSpacing: 6,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Your AI Racing Assistant',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 48),
                  PodiumButton(
                    label: 'Sign In',
                    expanded: true,
                    onPressed: () => context.go('/sign-in'),
                  ),
                  const SizedBox(height: 14),
                  PodiumOutlinedButton(
                    label: 'Create Account',
                    expanded: true,
                    onPressed: () => context.go('/sign-up'),
                  ),
                  const SizedBox(height: 48),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
