import 'dart:async';
import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../data/models/coaching_message.dart';

class CoachingBanner extends StatefulWidget {
  final CoachingMessage message;
  final VoidCallback? onDismissed;

  const CoachingBanner({
    super.key,
    required this.message,
    this.onDismissed,
  });

  @override
  State<CoachingBanner> createState() => _CoachingBannerState();
}

class _CoachingBannerState extends State<CoachingBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<Offset> _slideAnimation;
  Timer? _dismissTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

    _controller.forward();
    _dismissTimer = Timer(const Duration(seconds: 5), _dismiss);
  }

  void _dismiss() {
    _controller.reverse().then((_) {
      widget.onDismissed?.call();
    });
  }

  @override
  void dispose() {
    _dismissTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Color get _severityColor {
    switch (widget.message.severity) {
      case 'positive':
        return AppColors.green;
      case 'warning':
        return Colors.orange;
      default:
        return AppColors.cyan;
    }
  }

  IconData get _categoryIcon {
    switch (widget.message.category) {
      case 'braking':
        return Icons.speed;
      case 'racing_line':
        return Icons.route;
      case 'strategy':
        return Icons.psychology;
      case 'post_analysis':
        return Icons.analytics;
      default:
        return Icons.assistant;
    }
  }

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: _slideAnimation,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _severityColor.withValues(alpha: 0.4)),
        ),
        child: Row(
          children: [
            Icon(_categoryIcon, color: _severityColor, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                widget.message.message,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            GestureDetector(
              onTap: _dismiss,
              child: Icon(Icons.close, color: AppColors.textDim, size: 16),
            ),
          ],
        ),
      ),
    );
  }
}
