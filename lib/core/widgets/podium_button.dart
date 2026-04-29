import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';

/// Primary cyan pill button
class PodiumButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final Color? color;
  final Color? textColor;
  final double? width;
  final IconData? icon;
  final bool expanded;

  const PodiumButton({
    super.key,
    required this.label,
    this.onPressed,
    this.color,
    this.textColor,
    this.width,
    this.icon,
    this.expanded = false,
  });

  @override
  Widget build(BuildContext context) {
    final btn = ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: color ?? AppColors.cyan,
        foregroundColor: textColor ?? AppColors.background,
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
        shape: const StadiumBorder(),
        minimumSize: width != null ? Size(width!, 52) : const Size(0, 52),
      ),
      child: icon != null
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 20),
                const SizedBox(width: 8),
                Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              ],
            )
          : Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
    );

    return expanded ? SizedBox(width: double.infinity, child: btn) : btn;
  }
}

/// Outlined pill button
class PodiumOutlinedButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final Color? borderColor;
  final Color? textColor;
  final bool expanded;

  const PodiumOutlinedButton({
    super.key,
    required this.label,
    this.onPressed,
    this.borderColor,
    this.textColor,
    this.expanded = false,
  });

  @override
  Widget build(BuildContext context) {
    final btn = OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: textColor ?? AppColors.cyan,
        side: BorderSide(color: borderColor ?? AppColors.cyan, width: 1.5),
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
        shape: const StadiumBorder(),
        minimumSize: const Size(0, 52),
      ),
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
    );
    return expanded ? SizedBox(width: double.infinity, child: btn) : btn;
  }
}
