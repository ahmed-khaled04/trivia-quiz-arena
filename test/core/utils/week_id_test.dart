import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/core/utils/week_id.dart';

void main() {
  group('WeekId.of', () {
    test('gives the ISO week of a date', () {
      expect(WeekId.of(DateTime(2026, 12, 8)), '2026-W50');
      expect(WeekId.of(DateTime(2026, 6, 15)), '2026-W25');
    });

    test('pads single-digit weeks', () {
      expect(WeekId.of(DateTime(2026, 2, 2)), '2026-W06');
    });

    test('the week with the first Thursday is week 1', () {
      // 1 January 2026 is a Thursday.
      expect(WeekId.of(DateTime(2026, 1, 1)), '2026-W01');
      // That week started on Monday 29 December 2025.
      expect(WeekId.of(DateTime(2025, 12, 29)), '2026-W01');
      expect(WeekId.of(DateTime(2025, 12, 28)), '2025-W52');
    });

    test('early January can belong to last year\'s final week', () {
      // 2026 starts on a Thursday, so it has 53 weeks.
      expect(WeekId.of(DateTime(2027, 1, 1)), '2026-W53');
      expect(WeekId.of(DateTime(2027, 1, 3)), '2026-W53');
      expect(WeekId.of(DateTime(2027, 1, 4)), '2027-W01');
      expect(WeekId.of(DateTime(2021, 1, 3)), '2020-W53');
    });

    test('the week changes at midnight between Sunday and Monday', () {
      expect(WeekId.of(DateTime(2026, 12, 13, 23, 59, 59)), '2026-W50');
      expect(WeekId.of(DateTime(2026, 12, 14)), '2026-W51');
    });

    test('uses only the calendar day, not the time or time zone', () {
      expect(WeekId.of(DateTime(2026, 12, 8, 0, 0)), '2026-W50');
      expect(WeekId.of(DateTime(2026, 12, 8, 23, 59)), '2026-W50');
      expect(WeekId.of(DateTime.utc(2026, 12, 8, 12)), '2026-W50');
    });

    test('over several years, the id only changes on Mondays', () {
      var day = DateTime(2024);
      var previous = WeekId.of(day);
      for (var i = 0; i < 365 * 4; i++) {
        day = DateTime(day.year, day.month, day.day + 1);
        final current = WeekId.of(day);
        if (day.weekday == DateTime.monday) {
          expect(current, isNot(previous), reason: '$day starts a new week');
        } else {
          expect(current, previous, reason: '$day is in the same week');
        }
        previous = current;
      }
    });
  });

  group('WeekId.startOf', () {
    test('gives the Monday of the week at midnight', () {
      expect(
        WeekId.startOf(DateTime(2026, 12, 9, 15, 30)),
        DateTime(2026, 12, 7),
      );
      expect(
        WeekId.startOf(DateTime(2026, 12, 13, 23, 59)),
        DateTime(2026, 12, 7),
      );
    });

    test('a Monday is its own start', () {
      expect(WeekId.startOf(DateTime(2026, 12, 7, 9)), DateTime(2026, 12, 7));
    });

    test('works across the new year', () {
      expect(WeekId.startOf(DateTime(2027, 1, 1)), DateTime(2026, 12, 28));
    });

    test('the start is in the same week', () {
      final date = DateTime(2027, 1, 2);
      expect(WeekId.of(WeekId.startOf(date)), WeekId.of(date));
    });
  });
}
