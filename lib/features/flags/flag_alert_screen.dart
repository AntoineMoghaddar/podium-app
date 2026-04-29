import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme/app_colors.dart';
import '../../data/models/models.dart';

class FlagAlertScreen extends StatelessWidget {
  final String flagTypeStr;

  const FlagAlertScreen({super.key, required this.flagTypeStr});

  FlagType get _flag {
    return FlagType.values.firstWhere(
      (f) => f.name == flagTypeStr,
      orElse: () => FlagType.green,
    );
  }

  @override
  Widget build(BuildContext context) {
    final flag = _flag;
    final isLight = flag == FlagType.yellow || flag == FlagType.white || flag == FlagType.green;

    return GestureDetector(
      onTap: () => context.pop(),
      child: Scaffold(
        backgroundColor: flag.color,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Flag icon
              Icon(
                flag == FlagType.finish ? Icons.flag_rounded : Icons.outlined_flag_rounded,
                size: 80,
                color: isLight ? AppColors.background : Colors.white,
              ),
              const SizedBox(height: 32),
              Text(
                flag.title,
                style: TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w800,
                  color: isLight ? AppColors.background : Colors.white,
                  letterSpacing: 4,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                flag.subtitle,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: isLight
                      ? AppColors.background.withValues(alpha: 0.7)
                      : Colors.white.withValues(alpha: 0.7),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 48),
              Text(
                'Tap anywhere to dismiss',
                style: TextStyle(
                  fontSize: 12,
                  color: isLight
                      ? AppColors.background.withValues(alpha: 0.5)
                      : Colors.white.withValues(alpha: 0.5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
