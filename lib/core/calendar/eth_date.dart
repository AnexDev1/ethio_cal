/// Pure-Dart calendar arithmetic. Everything goes through the Julian Day
/// Number (JDN), so converting between calendars is exact and timezone-free.
library;

int _floorDiv(int a, int b) => (a - (a % b)) ~/ b;

/// JDN of a proleptic Gregorian date.
int gregorianToJdn(int y, int m, int d) =>
    _floorDiv(DateTime.utc(y, m, d).millisecondsSinceEpoch, 86400000) + 2440588;

/// JDN of a Julian-calendar date (used by the Easter computus only).
int julianToJdn(int y, int m, int d) {
  final a = (14 - m) ~/ 12;
  final yy = y + 4800 - a;
  final mm = m + 12 * a - 3;
  return d + (153 * mm + 2) ~/ 5 + 365 * yy + yy ~/ 4 - 32083;
}

/// UTC midnight of the civil day [jdn]. Only its y/m/d fields are meaningful.
DateTime jdnToGregorian(int jdn) =>
    DateTime.fromMillisecondsSinceEpoch((jdn - 2440588) * 86400000, isUtc: true);

/// ISO weekday (1 = Monday ... 7 = Sunday).
int weekdayOfJdn(int jdn) => jdn % 7 + 1;

/// A day in the Ethiopian calendar (Amete Mihret era).
class EthDate implements Comparable<EthDate> {
  final int year, month, day;
  const EthDate(this.year, this.month, this.day);

  static const _epoch = 1723856;

  factory EthDate.fromJdn(int jdn) {
    final r = (jdn - _epoch) % 1461;
    final n = r % 365 + 365 * (r ~/ 1460);
    final year = 4 * _floorDiv(jdn - _epoch, 1461) + r ~/ 365 - r ~/ 1460;
    return EthDate(year, n ~/ 30 + 1, n % 30 + 1);
  }

  /// Uses the calendar fields of [dt] as they stand (local or UTC).
  factory EthDate.fromDateTime(DateTime dt) =>
      EthDate.fromJdn(gregorianToJdn(dt.year, dt.month, dt.day));

  factory EthDate.today() => EthDate.fromDateTime(DateTime.now());

  int get jdn =>
      _epoch + 365 * year + _floorDiv(year, 4) + 30 * month + day - 31;

  /// Gregorian y/m/d of this day, as a UTC DateTime.
  DateTime get gregorian => jdnToGregorian(jdn);

  /// Local instant at [minutes] past midnight on this day.
  DateTime at(int minutes) {
    final g = gregorian;
    return DateTime(g.year, g.month, g.day, minutes ~/ 60, minutes % 60);
  }

  int get weekday => weekdayOfJdn(jdn);
  int get dayOfYear => (month - 1) * 30 + day;

  static bool isLeap(int year) => year % 4 == 3;
  static int daysInMonth(int year, int month) =>
      month < 13 ? 30 : (isLeap(year) ? 6 : 5);
  static int daysInYear(int year) => isLeap(year) ? 366 : 365;
  static bool isValid(int y, int m, int d) =>
      y >= 1 && m >= 1 && m <= 13 && d >= 1 && d <= daysInMonth(y, m);

  EthDate addDays(int n) => EthDate.fromJdn(jdn + n);

  /// Moves by whole months, clamping the day (Pagume only has 5 or 6).
  EthDate addMonths(int n) {
    final total = year * 13 + (month - 1) + n;
    final y = _floorDiv(total, 13), m = total % 13 + 1;
    final max = daysInMonth(y, m);
    return EthDate(y, m, day > max ? max : day);
  }

  int differenceInDays(EthDate other) => jdn - other.jdn;

  @override
  int compareTo(EthDate other) => jdn.compareTo(other.jdn);
  @override
  bool operator ==(Object other) =>
      other is EthDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;
  @override
  int get hashCode => Object.hash(year, month, day);
  @override
  String toString() => '$year-$month-$day';
}

/// Exact calendar gap between two days, in Ethiopian years, months and days.
({int years, int months, int days}) ethiopianAge(EthDate from, EthDate to) {
  if (from.compareTo(to) > 0) return ethiopianAge(to, from);
  var months = (to.year - from.year) * 13 + to.month - from.month;
  // addMonths clamps in Pagume, so step back until the anchor is not after [to].
  while (months > 0 && from.addMonths(months).compareTo(to) > 0) {
    months--;
  }
  var years = to.year - from.year;
  if (to.month < from.month || (to.month == from.month && to.day < from.day)) {
    final lastDay = EthDate.daysInMonth(to.year, to.month);
    // Someone born on Pagume 6 has their birthday on Pagume 5 in short years.
    final pagume = from.month == 13 && to.month == 13 && to.day == lastDay;
    if (!pagume) years--;
  }
  final anchor = from.addMonths(years * 13);
  var m = 0;
  while (anchor.addMonths(m + 1).compareTo(to) <= 0 && m < 12) {
    m++;
  }
  return (years: years, months: m, days: to.jdn - anchor.addMonths(m).jdn);
}

/// Ge'ez numerals: 1 -> ፩, 2019 -> ፳፻፲፱.
String toGeez(int n) {
  if (n <= 0) return '$n';
  const ones = ['', '፩', '፪', '፫', '፬', '፭', '፮', '፯', '፰', '፱'];
  const tens = ['', '፲', '፳', '፴', '፵', '፶', '፷', '፸', '፹', '፺'];
  final groups = <int>[];
  for (var v = n; v > 0; v ~/= 100) {
    groups.add(v % 100);
  }
  final sb = StringBuffer();
  for (var i = groups.length - 1; i >= 0; i--) {
    final g = groups[i];
    final isHundreds = i.isOdd;
    // A bare 1 is silent before ፻, and before a leading ፼.
    final silentOne = g == 1 && (isHundreds || (i > 0 && i == groups.length - 1));
    if (!silentOne) sb.write(tens[g ~/ 10] + ones[g % 10]);
    if (isHundreds) {
      if (g != 0) sb.write('፻');
    } else if (i > 0) {
      sb.write('፼');
    }
  }
  return sb.toString();
}

/// Reads a Ge'ez numeral; null when [s] is not one.
int? fromGeez(String s) {
  const ones = '፩፪፫፬፭፮፯፰፱', tens = '፲፳፴፵፶፷፸፹፺';
  var total = 0, hundreds = 0, pair = 0;
  if (s.isEmpty) return null;
  for (final c in s.split('')) {
    if (ones.contains(c)) {
      pair += ones.indexOf(c) + 1;
    } else if (tens.contains(c)) {
      pair += (tens.indexOf(c) + 1) * 10;
    } else if (c == '፻') {
      hundreds += (pair == 0 ? 1 : pair) * 100;
      pair = 0;
    } else if (c == '፼') {
      final group = hundreds + pair;
      total = (total + (group == 0 ? 1 : group)) * 10000;
      hundreds = pair = 0;
    } else {
      return null;
    }
  }
  return total + hundreds + pair;
}

/// The Ethiopian 12-hour clock, which starts counting at sunrise (06:00).
class EthTime {
  /// 1-12.
  final int hour;
  final int minute;

  /// 0 morning, 1 afternoon, 2 evening, 3 night. Index into the period names.
  final int period;
  const EthTime(this.hour, this.minute, this.period);

  factory EthTime.fromMinutes(int minutes) {
    final h24 = minutes ~/ 60 % 24;
    final h = (h24 + 6) % 12;
    return EthTime(h == 0 ? 12 : h, minutes % 60, ((h24 + 18) % 24) ~/ 6);
  }
  factory EthTime.fromDateTime(DateTime t) =>
      EthTime.fromMinutes(t.hour * 60 + t.minute);

  /// Minutes past (western) midnight.
  int get minutes => ((hour % 12 + 6 + (period >= 2 ? 12 : 0)) % 24) * 60 + minute;

  String get label => '$hour:${minute.toString().padLeft(2, '0')}';
}
