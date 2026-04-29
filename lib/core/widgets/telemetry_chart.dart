import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';

class TelemetryChart extends StatelessWidget {
  final List<FlSpot> userSpots;
  final List<FlSpot> referenceSpots;
  final Color lineColor;
  final Color refColor;
  final String label;
  final double height;

  const TelemetryChart({
    super.key,
    required this.userSpots,
    this.referenceSpots = const [],
    this.lineColor = AppColors.cyan,
    this.refColor = AppColors.textDim,
    this.label = '',
    this.height = 200,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: LineChart(
        LineChartData(
          gridData: FlGridData(
            show: true,
            drawHorizontalLine: true,
            drawVerticalLine: false,
            horizontalInterval: null,
            getDrawingHorizontalLine: (_) => FlLine(
              color: AppColors.border,
              strokeWidth: 0.3,
            ),
          ),
          titlesData: const FlTitlesData(
            leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          borderData: FlBorderData(show: false),
          lineBarsData: [
            if (referenceSpots.isNotEmpty)
              LineChartBarData(
                spots: referenceSpots,
                isCurved: true,
                color: refColor.withValues(alpha: 0.4),
                barWidth: 1.5,
                isStrokeCapRound: true,
                dotData: const FlDotData(show: false),
              ),
            LineChartBarData(
              spots: userSpots,
              isCurved: true,
              color: lineColor,
              barWidth: 2.5,
              isStrokeCapRound: true,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                color: lineColor.withValues(alpha: 0.06),
              ),
            ),
          ],
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => AppColors.surfaceLight,
              getTooltipItems: (spots) => spots.map((s) =>
                LineTooltipItem(
                  s.y.toStringAsFixed(1),
                  TextStyle(color: lineColor, fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ).toList(),
            ),
          ),
        ),
      ),
    );
  }
}
