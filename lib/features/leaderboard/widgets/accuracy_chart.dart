import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/theme_context.dart';
import '../../../data/models/category_accuracy.dart';

/// Bar chart of the player's accuracy in each category (0-100%), with a
/// legend underneath that names every bar.
///
/// Bar `i` uses `quizColors.categoryAccents[i % length]`, and its legend
/// entry uses the same colour.
class AccuracyChart extends StatelessWidget {
  const AccuracyChart({super.key, required this.categories});

  final List<CategoryAccuracy> categories;

  /// Whole percentage for [category], e.g. 0.815 -> 82.
  static int percentOf(CategoryAccuracy category) =>
      (category.accuracy * 100).round();

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final colors = context.colors;
    final textTheme = context.textTheme;

    if (categories.isEmpty) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: spacing.lg),
        child: Text(
          'Play a few games to see your accuracy in each category.',
          textAlign: TextAlign.center,
          style: textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
        ),
      );
    }

    final accents = context.quizColors.categoryAccents;
    Color colorAt(int i) => accents[i % accents.length];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The legend below already reads out every value, so screen readers
        // skip the drawing itself.
        ExcludeSemantics(
          child: SizedBox(
            height: spacing.xl * 6,
            child: BarChart(_chartData(context, colorAt)),
          ),
        ),
        SizedBox(height: spacing.md),
        Wrap(
          spacing: spacing.md,
          runSpacing: spacing.sm,
          children: [
            for (var i = 0; i < categories.length; i++)
              _LegendEntry(
                color: colorAt(i),
                name: categories[i].categoryName,
                percent: percentOf(categories[i]),
              ),
          ],
        ),
      ],
    );
  }

  BarChartData _chartData(BuildContext context, Color Function(int i) colorAt) {
    final spacing = context.spacing;
    final colors = context.colors;
    final textTheme = context.textTheme;
    const step = 25.0;
    final hidden = AxisTitles(sideTitles: SideTitles(showTitles: false));

    return BarChartData(
      minY: 0,
      maxY: 100,
      alignment: BarChartAlignment.spaceAround,
      barGroups: [
        for (var i = 0; i < categories.length; i++)
          BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(
                toY: categories[i].accuracy * 100,
                color: colorAt(i),
                width: spacing.md,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(spacing.xs),
                ),
                // A faint full-height track behind each bar.
                backDrawRodData: BackgroundBarChartRodData(
                  show: true,
                  toY: 100,
                  color: colorAt(i).withValues(alpha: 0.12),
                ),
              ),
            ],
          ),
      ],
      titlesData: FlTitlesData(
        topTitles: hidden,
        rightTitles: hidden,
        bottomTitles: hidden,
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            interval: step,
            // Wide enough for "100%" on one line.
            reservedSize: spacing.xl + spacing.mdLg,
            getTitlesWidget: (value, meta) => SideTitleWidget(
              meta: meta,
              child: Text(
                '${value.round()}%',
                maxLines: 1,
                softWrap: false,
                style: textTheme.labelSmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      ),
      gridData: FlGridData(
        drawVerticalLine: false,
        horizontalInterval: step,
        getDrawingHorizontalLine: (_) =>
            FlLine(color: colors.outlineVariant, strokeWidth: 1),
      ),
      borderData: FlBorderData(show: false),
      barTouchData: BarTouchData(
        touchTooltipData: BarTouchTooltipData(
          getTooltipColor: (_) => colors.inverseSurface,
          fitInsideHorizontally: true,
          fitInsideVertically: true,
          getTooltipItem: (group, groupIndex, rod, rodIndex) {
            final category = categories[group.x];
            return BarTooltipItem(
              '${category.categoryName}\n'
              '${percentOf(category)}% '
              '(${category.correct}/${category.total})',
              textTheme.labelMedium!.copyWith(color: colors.onInverseSurface),
            );
          },
        ),
      ),
    );
  }
}

/// A coloured dot, a category name and its percentage.
class _LegendEntry extends StatelessWidget {
  const _LegendEntry({
    required this.color,
    required this.name,
    required this.percent,
  });

  final Color color;
  final String name;
  final int percent;

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final textTheme = context.textTheme;

    return Semantics(
      label: '$name: $percent percent correct',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: spacing.smMd,
            height: spacing.smMd,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          SizedBox(width: spacing.xs),
          Text(name, style: textTheme.labelMedium),
          SizedBox(width: spacing.xs),
          Text(
            '$percent%',
            style: textTheme.labelMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
