import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme/app_colors.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';
import '../../data/repositories/achievement_provider.dart';

class AchievementsScreen extends ConsumerWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final grouped = ref.watch(achievementsByCategoryProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.pop()),
        title: const Text('ACHIEVEMENTS'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final entry in grouped.entries) ...[
              const SizedBox(height: 20),
              SectionLabel(entry.key),
              const SizedBox(height: 14),
              Wrap(
                spacing: 16,
                runSpacing: 16,
                children: entry.value.map((a) => _BadgeTile(achievement: a)).toList(),
              ),
            ],
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

class _BadgeTile extends StatelessWidget {
  final Achievement achievement;
  const _BadgeTile({required this.achievement});

  @override
  Widget build(BuildContext context) {
    final size = (MediaQuery.of(context).size.width - 40 - 48) / 4;

    return SizedBox(
      width: size,
      child: Column(
        children: [
          Container(
            width: size * 0.8,
            height: size * 0.8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: achievement.isUnlocked
                  ? AppColors.cyan.withValues(alpha: 0.12)
                  : AppColors.surfaceLight,
              border: Border.all(
                color: achievement.isUnlocked
                    ? AppColors.cyan.withValues(alpha: 0.4)
                    : AppColors.border,
                width: 1.5,
              ),
            ),
            child: Center(
              child: achievement.isUnlocked
                  ? const Icon(Icons.emoji_events_rounded, color: AppColors.cyan, size: 24)
                  : const Icon(Icons.lock_rounded, color: AppColors.textDim, size: 20),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            achievement.title,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w500,
              color: achievement.isUnlocked ? AppColors.textPrimary : AppColors.textDim,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
