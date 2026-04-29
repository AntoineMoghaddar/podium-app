import 'dart:async';
import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';

/// Reusable "thinking / processing" screen shown during AI operations
class ThinkingScreen extends StatefulWidget {
  final String statusText;
  final VoidCallback? onComplete;
  final Duration duration;

  const ThinkingScreen({
    super.key,
    this.statusText = 'Sending out request...',
    this.onComplete,
    this.duration = const Duration(seconds: 3),
  });

  @override
  State<ThinkingScreen> createState() => _ThinkingScreenState();
}

class _ThinkingScreenState extends State<ThinkingScreen> {
  int _dotCount = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      setState(() => _dotCount = (_dotCount + 1) % 4);
    });
    Future.delayed(widget.duration, () {
      if (mounted) widget.onComplete?.call();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dots = '.' * _dotCount;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.cyan.withValues(alpha: 0.1),
              ),
              child: const Center(
                child: SizedBox(
                  width: 32,
                  height: 32,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: AppColors.cyan,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 32),
            Text(
              '${widget.statusText}$dots',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: AppColors.cyan,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
