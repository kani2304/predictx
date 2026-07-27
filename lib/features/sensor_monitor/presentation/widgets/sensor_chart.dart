import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../domain/entities/sensor_reading.dart';

class SensorLineChart extends StatelessWidget {
  final List<SensorChartPoint> data;
  final String label;
  final String unit;
  final Color  color;
  final double? warningLine;
  final double? criticalLine;
  final double height;

  const SensorLineChart({
    super.key,
    required this.data,
    required this.label,
    required this.unit,
    required this.color,
    this.warningLine,
    this.criticalLine,
    this.height = 160,
  });

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text('No data yet',
              style: AppTextStyles.bodySmall
                  .copyWith(color: AppColors.textHint)),
        ),
      );
    }

    final spots = data.asMap().entries.map((e) =>
        FlSpot(e.key.toDouble(), e.value.value)).toList();

    final maxY = (data.map((d) => d.value).reduce((a, b) => a > b ? a : b) *
                1.15)
            .ceilToDouble();
    final minY = (data.map((d) => d.value).reduce((a, b) => a < b ? a : b) *
                0.85)
            .floorToDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Legend
        Row(children: [
          Container(width: 16, height: 3,
              decoration: BoxDecoration(
                color: color, borderRadius: BorderRadius.circular(2))),
          const SizedBox(width: 6),
          Text(label,
              style: AppTextStyles.bodySmall
                  .copyWith(color: AppColors.textSecondary, fontSize: 11)),
          const Spacer(),
          if (data.isNotEmpty)
            Text(
              '${data.last.value.toStringAsFixed(1)} $unit',
              style: AppTextStyles.titleMedium
                  .copyWith(color: color, fontSize: 13),
            ),
        ]),
        const SizedBox(height: 10),

        SizedBox(
          height: height,
          child: LineChart(
            LineChartData(
              minY: minY,
              maxY: maxY,
              clipData: const FlClipData.all(),
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: (maxY - minY) / 4,
                getDrawingHorizontalLine: (_) => FlLine(
                  color: AppColors.cardBorder,
                  strokeWidth: 1,
                  dashArray: [4, 4],
                ),
              ),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 36,
                    getTitlesWidget: (v, _) => Text(
                      v.toStringAsFixed(0),
                      style: AppTextStyles.bodySmall
                          .copyWith(fontSize: 9,
                              color: AppColors.textSecondary),
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    interval: (spots.length / 4).ceilToDouble(),
                    getTitlesWidget: (v, _) {
                      final idx = v.toInt();
                      if (idx < 0 || idx >= data.length) {
                        return const SizedBox.shrink();
                      }
                      final t = data[idx].time;
                      return Text(
                        '${t.hour.toString().padLeft(2, '0')}:'
                        '${t.minute.toString().padLeft(2, '0')}',
                        style: AppTextStyles.bodySmall
                            .copyWith(fontSize: 9,
                                color: AppColors.textSecondary),
                      );
                    },
                  ),
                ),
                topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false)),
                rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false)),
              ),
              // Warning / critical horizontal lines
              extraLinesData: ExtraLinesData(
                horizontalLines: [
                  if (warningLine != null)
                    HorizontalLine(
                      y: warningLine!,
                      color: AppColors.warning.withOpacity(0.6),
                      strokeWidth: 1,
                      dashArray: [6, 3],
                      label: HorizontalLineLabel(
                        show: true,
                        style: TextStyle(
                          color: AppColors.warning,
                          fontSize: 9,
                        ),
                        labelResolver: (_) => 'WARN',
                        alignment: Alignment.topRight,
                      ),
                    ),
                  if (criticalLine != null)
                    HorizontalLine(
                      y: criticalLine!,
                      color: AppColors.critical.withOpacity(0.6),
                      strokeWidth: 1,
                      dashArray: [6, 3],
                      label: HorizontalLineLabel(
                        show: true,
                        style: TextStyle(
                          color: AppColors.critical,
                          fontSize: 9,
                        ),
                        labelResolver: (_) => 'CRIT',
                        alignment: Alignment.topRight,
                      ),
                    ),
                ],
              ),
              lineBarsData: [
                LineChartBarData(
                  spots: spots,
                  isCurved: true,
                  curveSmoothness: 0.35,
                  color: color,
                  barWidth: 2,
                  isStrokeCapRound: true,
                  dotData: const FlDotData(show: false),
                  belowBarData: BarAreaData(
                    show: true,
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        color.withOpacity(0.25),
                        color.withOpacity(0.0),
                      ],
                    ),
                  ),
                ),
              ],
              lineTouchData: LineTouchData(
                touchTooltipData: LineTouchTooltipData(
                  getTooltipColor: (_) => AppColors.surfaceVariant,
                  tooltipRoundedRadius: 8,
                  getTooltipItems: (spots) => spots.map((s) {
                    final idx = s.spotIndex;
                    final point = data[idx];
                    return LineTooltipItem(
                      '${point.value.toStringAsFixed(1)} $unit\n'
                      '${point.time.hour.toString().padLeft(2, '0')}:'
                      '${point.time.minute.toString().padLeft(2, '0')}',
                      AppTextStyles.bodySmall.copyWith(color: color),
                    );
                  }).toList(),
                ),
              ),
            ),
            duration: const Duration(milliseconds: 300),
          ),
        ),
      ],
    );
  }
}
