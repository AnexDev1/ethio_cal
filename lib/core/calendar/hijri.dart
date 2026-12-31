import 'calendar_data.dart';

/// Umm al-Qura dates for AH 1400-1500, from the table in calendar.json.
class HijriDate {
  final int year, month, day;
  const HijriDate(this.year, this.month, this.day);

  static final List<int> _starts = _buildStarts();

  static List<int> _buildStarts() {
    final d = CalendarData.instance;
    final starts = <int>[d.hijriStartJdn];
    for (final mask in d.hijriMasks) {
      for (var m = 0; m < 12; m++) {
        starts.add(starts.last + 29 + ((mask >> m) & 1));
      }
    }
    return starts;
  }

  /// Null outside the table (before 1979 or after 2076). [adjust] shifts the
  /// calendar to match a local moon sighting.
  static HijriDate? fromJdn(int jdn, {int adjust = 0}) {
    final j = jdn - adjust;
    if (j < _starts.first || j >= _starts.last) return null;
    var lo = 0, hi = _starts.length - 1;
    while (hi - lo > 1) {
      final mid = (lo + hi) >> 1;
      _starts[mid] <= j ? lo = mid : hi = mid;
    }
    return HijriDate(
      CalendarData.instance.hijriFirstYear + lo ~/ 12,
      lo % 12 + 1,
      j - _starts[lo] + 1,
    );
  }

  static int? toJdn(int year, int month, int day, {int adjust = 0}) {
    final i = (year - CalendarData.instance.hijriFirstYear) * 12 + month - 1;
    if (i < 0 || i >= _starts.length - 1) return null;
    return _starts[i] + day - 1 + adjust;
  }

  static int daysInMonth(int year, int month) {
    final i = (year - CalendarData.instance.hijriFirstYear) * 12 + month - 1;
    return i < 0 || i >= _starts.length - 1 ? 30 : _starts[i + 1] - _starts[i];
  }
}
