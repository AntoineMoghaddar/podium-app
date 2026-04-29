import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme/app_colors.dart';
import '../../core/widgets/widgets.dart';
import '../../data/repositories/auth_provider.dart';

class HqScreen extends ConsumerWidget {
  const HqScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        title: const Text('HEADQUARTERS'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const Spacer(flex: 1),
              const SectionLabel('COMMAND CENTER'),
              const SizedBox(height: 32),
              // Menu grid
              Wrap(
                spacing: 28,
                runSpacing: 28,
                alignment: WrapAlignment.center,
                children: [
                  CircularMenuButton(
                    icon: Icons.group_rounded,
                    label: 'Your Team',
                    onTap: () => context.push('/team'),
                  ),
                  CircularMenuButton(
                    icon: Icons.mail_rounded,
                    label: 'Mail',
                    iconColor: AppColors.textPrimary,
                    onTap: () => context.push('/mail'),
                  ),
                  CircularMenuButton(
                    icon: Icons.emoji_events_rounded,
                    label: 'Achievements',
                    iconColor: AppColors.hqYellow,
                    onTap: () => context.push('/achievements'),
                  ),
                  CircularMenuButton(
                    icon: Icons.settings_rounded,
                    label: 'Settings',
                    iconColor: AppColors.textSecondary,
                    onTap: () => context.push('/settings/personal'),
                  ),
                  CircularMenuButton(
                    icon: Icons.logout_rounded,
                    label: 'Logout',
                    iconColor: AppColors.red,
                    onTap: () {
                      ref.read(authProvider.notifier).signOut();
                      context.go('/welcome');
                    },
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
