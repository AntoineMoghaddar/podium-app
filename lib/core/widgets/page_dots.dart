import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';

class PageDots extends StatelessWidget {
  final int count;
  final int activeIndex;

  const PageDots({super.key, required this.count, required this.activeIndex});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(count, (i) {
        final isActive = i == activeIndex;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: isActive ? 24 : 8,
          height: 8,
          decoration: BoxDecoration(
            color: isActive ? AppColors.cyan : AppColors.textDim,
            borderRadius: BorderRadius.circular(4),
          ),
        );
      }),
    );
  }
}
