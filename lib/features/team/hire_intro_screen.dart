import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme/app_colors.dart';
import '../../core/widgets/widgets.dart';
import '../../data/repositories/onboarding_provider.dart';

class HireIntroScreen extends ConsumerWidget {
  const HireIntroScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.pop()),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const Spacer(flex: 1),
              const SectionLabel('HIRE YOUR FIRST ASSISTANT'),
              const SizedBox(height: 20),
              const Text(
                'Ready to bring it\nto the next level?',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  height: 1.2,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              const Text(
                "We'll ask you a few questions to find the perfect AI assistant for your racing needs.",
                style: TextStyle(fontSize: 14, color: AppColors.textSecondary, height: 1.5),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              const Text(
                'Is your team name already set online?',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: PodiumButton(
                      label: 'Yes',
                      onPressed: () {
                        ref.read(onboardingProvider.notifier).setTeamName(true);
                        context.push('/team/hire/questionnaire');
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: PodiumOutlinedButton(
                      label: 'No',
                      onPressed: () {
                        ref.read(onboardingProvider.notifier).setTeamName(false);
                        context.push('/team/hire/questionnaire');
                      },
                    ),
                  ),
                ],
              ),
              const Spacer(flex: 2),
            ],
          ),
        ),
      ),
    );
  }
}
