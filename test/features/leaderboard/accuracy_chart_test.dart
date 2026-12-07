import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/theme/app_theme.dart';
import 'package:quiz_arena/core/theme/quiz_colors.dart';
import 'package:quiz_arena/data/models/category_accuracy.dart';
import 'package:quiz_arena/features/leaderboard/widgets/accuracy_chart.dart';

const _categories = [
  CategoryAccuracy(categoryName: 'Science & Nature', correct: 52, total: 64),
  CategoryAccuracy(categoryName: 'History', correct: 30, total: 50),
  CategoryAccuracy(categoryName: 'Art', correct: 12, total: 20),
];

Widget _wrap(List<CategoryAccuracy> categories, {ThemeData? theme}) =>
    MaterialApp(
      theme: theme ?? AppTheme.light,
      home: Scaffold(
        body: SingleChildScrollView(
          child: AccuracyChart(categories: categories),
        ),
      ),
    );

BarChartData _data(WidgetTester tester) =>
    tester.widget<BarChart>(find.byType(BarChart)).data;

void main() {
  testWidgets('draws one bar per category at its accuracy', (tester) async {
    await tester.pumpWidget(_wrap(_categories));
    await tester.pumpAndSettle();

    final groups = _data(tester).barGroups;
    expect(groups, hasLength(3));
    // 52 / 64 = 81.25%, 30 / 50 = 60%, 12 / 20 = 60%.
    expect(groups[0].barRods.single.toY, closeTo(81.25, 0.001));
    expect(groups[1].barRods.single.toY, closeTo(60, 0.001));
    expect(_data(tester).maxY, 100);
  });

  testWidgets('colours bars with the category accents, in order', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(_categories));
    await tester.pumpAndSettle();

    final accents = AppTheme.light.extension<QuizColors>()!.categoryAccents;
    final colors = [
      for (final g in _data(tester).barGroups) g.barRods.single.color,
    ];
    expect(colors, [accents[0], accents[1], accents[2]]);
  });

  testWidgets('colours wrap around when there are more categories than '
      'accents', (tester) async {
    final accents = AppTheme.light.extension<QuizColors>()!.categoryAccents;
    final many = [
      for (var i = 0; i <= accents.length; i++)
        CategoryAccuracy(categoryName: 'C$i', correct: 1, total: 2),
    ];
    await tester.pumpWidget(_wrap(many));
    await tester.pumpAndSettle();

    final groups = _data(tester).barGroups;
    expect(groups.last.barRods.single.color, accents[0]);
  });

  testWidgets('the legend names every category with its percentage', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(_categories));
    await tester.pumpAndSettle();

    expect(find.text('Science & Nature'), findsOneWidget);
    expect(find.text('81%'), findsOneWidget);
    expect(find.text('History'), findsOneWidget);
    expect(find.text('Art'), findsOneWidget);
    expect(find.text('60%'), findsNWidgets(2));
  });

  testWidgets('shows a hint instead of an empty chart', (tester) async {
    await tester.pumpWidget(_wrap(const []));

    expect(find.byType(BarChart), findsNothing);
    expect(find.textContaining('Play a few games'), findsOneWidget);
  });

  testWidgets('renders in dark mode without errors', (tester) async {
    await tester.pumpWidget(_wrap(_categories, theme: AppTheme.dark));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(BarChart), findsOneWidget);
  });

  test('percentOf rounds to a whole percentage', () {
    expect(AccuracyChart.percentOf(_categories[0]), 81);
    expect(
      AccuracyChart.percentOf(
        const CategoryAccuracy(categoryName: 'X', correct: 0, total: 0),
      ),
      0,
    );
  });
}
