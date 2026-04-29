import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme/app_colors.dart';
import '../../core/widgets/widgets.dart';

class HireResultsScreen extends StatelessWidget {
  const HireResultsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const Spacer(flex: 2),
              Container(
                width: 80, height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.green.withValues(alpha: 0.12),
                  border: Border.all(color: AppColors.green.withValues(alpha: 0.3), width: 2),
                ),
                child: const Icon(Icons.check_rounded, color: AppColors.green, size: 40),
              ),
              const SizedBox(height: 24),
              const Text(
                'Request sent!',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 12),
              const Text(
                'We\'re searching for the best candidates that match your preferences. Check your Mail for applicant profiles.',
                style: TextStyle(fontSize: 14, color: AppColors.textSecondary, height: 1.5),
                textAlign: TextAlign.center,
              ),
              const Spacer(flex: 3),
              PodiumButton(
                label: 'Check Mail',
                expanded: true,
                onPressed: () => context.go('/mail'),
              ),
              const SizedBox(height: 12),
              PodiumOutlinedButton(
                label: 'Back to Team',
                expanded: true,
                onPressed: () => context.go('/team'),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}
