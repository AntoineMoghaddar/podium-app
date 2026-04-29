import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';

class CustomKeypad extends StatelessWidget {
  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback onSubmit;
  final bool canSubmit;

  const CustomKeypad({
    super.key,
    required this.onDigit,
    required this.onBackspace,
    required this.onSubmit,
    this.canSubmit = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _row(['1', '2', '3']),
        const SizedBox(height: 12),
        _row(['4', '5', '6']),
        const SizedBox(height: 12),
        _row(['7', '8', '9']),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _keyButton(Icons.backspace_outlined, isIcon: true, onTap: onBackspace)),
            const SizedBox(width: 12),
            Expanded(child: _digitButton('0')),
            const SizedBox(width: 12),
            Expanded(child: _submitButton()),
          ],
        ),
      ],
    );
  }

  Widget _row(List<String> digits) {
    return Row(
      children: digits.map((d) {
        final idx = digits.indexOf(d);
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(left: idx > 0 ? 12 : 0),
            child: _digitButton(d),
          ),
        );
      }).toList(),
    );
  }

  Widget _digitButton(String digit) {
    return GestureDetector(
      onTap: () => onDigit(digit),
      child: Container(
        height: 60,
        decoration: BoxDecoration(
          color: AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border, width: 0.5),
        ),
        child: Center(
          child: Text(
            digit,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _keyButton(IconData icon, {required bool isIcon, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 60,
        decoration: BoxDecoration(
          color: AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border, width: 0.5),
        ),
        child: Center(
          child: Icon(icon, color: AppColors.textSecondary, size: 24),
        ),
      ),
    );
  }

  Widget _submitButton() {
    return GestureDetector(
      onTap: canSubmit ? onSubmit : null,
      child: Container(
        height: 60,
        decoration: BoxDecoration(
          color: canSubmit ? AppColors.cyan : AppColors.cyanDim.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Icon(
            Icons.check_rounded,
            color: canSubmit ? AppColors.background : AppColors.textDim,
            size: 28,
          ),
        ),
      ),
    );
  }
}
