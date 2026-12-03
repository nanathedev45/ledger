// lib/utils/date_format.dart
//
// Tiny date formatter — avoids the `intl` package (flaky network + Dart 2.19
// pinning pain). Format: `yyyy-MM-dd HH:mm` (24-hour).
// Add more formats here when reports need them; keep it pure & testable.

String _two(int n) => n.toString().padLeft(2, '0');

String formatDateTime(DateTime dt) {
  final y = dt.year.toString().padLeft(4, '0');
  final mo = _two(dt.month);
  final d = _two(dt.day);
  final h = _two(dt.hour);
  final mi = _two(dt.minute);
  return '$y-$mo-$d $h:$mi';
}

const _weekdaysShort = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _weekdaysLong = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];
const _monthsShort = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];
const _monthsLong = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// `14:05`
String formatTime(DateTime dt) => '${_two(dt.hour)}:${_two(dt.minute)}';

/// `Thu, 3 Dec 2026`
String formatDayMedium(DateTime dt) =>
    '${_weekdaysShort[dt.weekday - 1]}, ${dt.day} ${_monthsShort[dt.month - 1]} ${dt.year}';

/// `December 2026`
String formatMonthYear(DateTime dt) =>
    '${_monthsLong[dt.month - 1]} ${dt.year}';

/// Single-letter weekday headers, Monday first: M T W T F S S.
List<String> get weekdayInitials =>
    _weekdaysShort.map((d) => d.substring(0, 1)).toList();

/// "Today", "Yesterday", or the weekday name (e.g. "Monday").
String relativeDayLabel(DateTime day, DateTime now) {
  final d = DateTime(day.year, day.month, day.day);
  final today = DateTime(now.year, now.month, now.day);
  if (d == today) return 'Today';
  if (d == DateTime(today.year, today.month, today.day - 1)) {
    return 'Yesterday';
  }
  return _weekdaysLong[d.weekday - 1];
}
