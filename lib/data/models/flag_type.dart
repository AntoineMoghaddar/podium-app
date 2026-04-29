import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';

enum FlagType {
  blue('BLUE FLAG', 'LET FASTER CAR PASS', AppColors.flagBlue),
  yellow('YELLOW FLAG', 'CAUTION - SLOW DOWN', AppColors.flagYellow),
  doubleYellow('DOUBLE YELLOW', 'SIGNIFICANT DANGER', AppColors.flagYellow),
  green('GREEN FLAG', 'TRACK CLEAR', AppColors.flagGreen),
  red('RED FLAG', 'SESSION STOPPED', AppColors.flagRed),
  white('WHITE FLAG', 'SLOW VEHICLE AHEAD', AppColors.flagWhite),
  finish('CHEQUERED FLAG', 'SESSION COMPLETE', AppColors.textPrimary),
  meatball('BLACK & ORANGE', 'MECHANICAL ISSUE - PIT', AppColors.flagOrange);

  final String title;
  final String subtitle;
  final Color color;

  const FlagType(this.title, this.subtitle, this.color);
}
