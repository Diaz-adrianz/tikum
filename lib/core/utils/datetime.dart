import 'package:intl/intl.dart';
import 'package:tikum/core/strings.dart';
import 'package:timezone/timezone.dart' as tz;

final tz.Location jakarta = tz.getLocation('Asia/Jakarta');

DateTime parseUtc(Object? value) {
  if (value == null) {
    throw ArgumentError.notNull('value');
  }
  if (value is DateTime) {
    return value.toUtc();
  }
  return DateTime.parse(value.toString()).toUtc();
}

tz.TZDateTime toJakarta(DateTime instant) =>
    tz.TZDateTime.from(instant.toUtc(), jakarta);

DateTime toUtc(tz.TZDateTime instant) => instant.toUtc();

DateTime jakartaToday() {
  final now = tz.TZDateTime.now(jakarta);
  return tz.TZDateTime(jakarta, now.year, now.month, now.day);
}

({DateTime from, DateTime to}) dayRangeJakarta(DateTime day) {
  final local = toJakarta(day);
  final start = tz.TZDateTime(jakarta, local.year, local.month, local.day);
  final end = tz.TZDateTime(jakarta, local.year, local.month, local.day + 1);
  return (from: start.toUtc(), to: end.toUtc());
}

({DateTime from, DateTime to}) weekRangeJakarta(DateTime day) {
  final local = toJakarta(day);
  final monday = local.subtract(Duration(days: local.weekday - 1));
  final start = tz.TZDateTime(jakarta, monday.year, monday.month, monday.day);
  final end = tz.TZDateTime(jakarta, monday.year, monday.month, monday.day + 7);
  return (from: start.toUtc(), to: end.toUtc());
}

({DateTime from, DateTime to}) monthRangeJakarta(
  DateTime day, {
  int monthOffset = 0,
}) {
  final local = toJakarta(day);
  final start = tz.TZDateTime(
    jakarta,
    local.year,
    local.month + monthOffset,
    1,
  );
  final end = tz.TZDateTime(
    jakarta,
    local.year,
    local.month + monthOffset + 1,
    1,
  );
  return (from: start.toUtc(), to: end.toUtc());
}

String formatCardDate(DateTime utcStart) {
  final local = toJakarta(utcStart);
  final now = toJakarta(DateTime.now());
  final time = DateFormat('HH.mm', 'id_ID').format(local);

  if (_sameDate(local, now)) {
    return '${S.today}, $time';
  }
  if (_sameDate(local, now.add(const Duration(days: 1)))) {
    return '${S.tomorrow}, $time';
  }
  return '${DateFormat('EEE, d MMM', 'id_ID').format(local)} · $time';
}

String formatEventSchedule(DateTime utcStart, DateTime utcEnd) {
  final start = toJakarta(utcStart);
  final end = toJakarta(utcEnd);
  final startTime = DateFormat('HH.mm', 'id_ID').format(start);
  final endTime = DateFormat('HH.mm', 'id_ID').format(end);

  if (_sameDate(start, end)) {
    final date = DateFormat('EEE, d MMM yyyy', 'id_ID').format(start);
    return '$date · $startTime–$endTime ${S.wib}';
  }

  final startDate = DateFormat('EEE, d MMM yyyy', 'id_ID').format(start);
  final endDate = DateFormat('EEE, d MMM yyyy', 'id_ID').format(end);
  return '$startDate · $startTime – $endDate · $endTime ${S.wib}';
}

String formatDateOnly(DateTime instant) {
  final local = toJakarta(instant);
  return DateFormat('EEE, d MMM yyyy', 'id_ID').format(local);
}

String formatTimeOnly(DateTime instant) {
  final local = toJakarta(instant);
  return DateFormat('HH.mm', 'id_ID').format(local);
}

bool _sameDate(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
