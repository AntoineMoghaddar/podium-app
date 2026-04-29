import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../app/theme/app_colors.dart';
import '../../core/widgets/widgets.dart';
import '../../data/repositories/settings_provider.dart';

class SubscriptionScreen extends ConsumerWidget {
  const SubscriptionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.pop()),
        title: const Text('SUBSCRIPTION'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionLabel('CURRENT PLAN'),
            const SizedBox(height: 12),
            PodiumCard(
              borderColor: AppColors.cyan.withValues(alpha: 0.3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.cyan.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          settings.subscriptionPlan,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.cyan),
                        ),
                      ),
                      const Spacer(),
                      const Text('Active', style: TextStyle(fontSize: 12, color: AppColors.green, fontWeight: FontWeight.w600)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _infoRow('Renewal Date', settings.renewalDate != null ? DateFormat('MMMM d, yyyy').format(settings.renewalDate!) : 'N/A'),
                  const SizedBox(height: 8),
                  _infoRow('Member Since', settings.memberSince != null ? DateFormat('MMMM d, yyyy').format(settings.memberSince!) : 'N/A'),
                ],
              ),
            ),
            const SizedBox(height: 24),
            PodiumCard(
              borderColor: AppColors.orange.withValues(alpha: 0.3),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, color: AppColors.orange, size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Plan changes can only be made on the Pod1um.ai website.\n\nwww.pod1um.ai/account',
                      style: TextStyle(fontSize: 12, color: AppColors.orange.withValues(alpha: 0.8), height: 1.5),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textDim)),
        Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
      ],
    );
  }
}
