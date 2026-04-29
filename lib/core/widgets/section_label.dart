import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';

/// Cyan uppercase section subtitle used across many screens
class SectionLabel extends StatelessWidget {
  final String text;

  const SectionLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: AppColors.cyan,
        letterSpacing: 2.0,
      ),
    );
  }
}
