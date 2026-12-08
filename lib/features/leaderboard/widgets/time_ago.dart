/// "Today", "Yesterday" or "N days ago" for [then], counted in calendar
/// days up to [now]. Times later today (or in the future) count as today.
String timeAgo(DateTime then, DateTime now) {
  final hours = DateTime(
    now.year,
    now.month,
    now.day,
  ).difference(DateTime(then.year, then.month, then.day)).inHours;
  // Rounding hours keeps a daylight-saving day (23 or 25 h) at one day.
  final days = (hours / 24).round();
  if (days <= 0) return 'Today';
  if (days == 1) return 'Yesterday';
  return '$days days ago';
}
