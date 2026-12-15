/// ISO 8601 week ids such as `2026-W50`, used to name the weekly
/// leaderboard (`leaderboard_weekly/{weekId}`) and to tag each queued score
/// with the week it was played in.
///
/// ISO weeks start on Monday, so the weekly leaderboard resets every Monday.
/// Week 1 is the week that contains the year's first Thursday, which means
/// the first days of January can belong to the last week of the previous
/// year, and the last days of December to week 1 of the next year.
abstract final class WeekId {
  /// The ISO week id of the calendar day of [date], e.g. `2026-W50`.
  ///
  /// Only the year, month and day of [date] are used, so pass a local time
  /// to have the week change at midnight between Sunday and Monday.
  static String of(DateTime date) {
    final day = _calendarDay(date);
    // The ISO week belongs to the year of its Thursday.
    final thursday = day.add(Duration(days: DateTime.thursday - day.weekday));
    final firstOfYear = DateTime.utc(thursday.year);
    final week = thursday.difference(firstOfYear).inDays ~/ 7 + 1;
    return '${thursday.year}-W${week.toString().padLeft(2, '0')}';
  }

  /// The Monday that starts the ISO week of [date], at midnight.
  static DateTime startOf(DateTime date) {
    final day = _calendarDay(date);
    final monday = day.subtract(Duration(days: day.weekday - DateTime.monday));
    return DateTime(monday.year, monday.month, monday.day);
  }

  /// [date]'s calendar day as a UTC midnight, so that adding whole days is
  /// not shifted by daylight-saving changes.
  static DateTime _calendarDay(DateTime date) =>
      DateTime.utc(date.year, date.month, date.day);
}
