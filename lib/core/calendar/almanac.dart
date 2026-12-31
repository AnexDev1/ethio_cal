import 'bahire_hasab.dart';
import 'calendar_data.dart';
import 'eth_date.dart';
import 'hijri.dart';

class Holiday {
  final HolidayDef def;
  final int jdn;
  const Holiday(this.def, this.jdn);
  EthDate get date => EthDate.fromJdn(jdn);
}

class FastDay {
  /// Key into CalendarData.fasts.
  final String id;

  /// 1-based position and length of the season.
  final int day, total;
  const FastDay(this.id, this.day, this.total);
  bool get isSeason => total > 1;
}

class FastSeason {
  final String id;
  final int start, end;
  const FastSeason(this.id, this.start, this.end);
}

/// Christmas is Tahsas 29, or 28 in the year after a leap year.
int gennaDay(int year) => year % 4 == 0 ? 28 : 29;

/// Answers "what is this day?" for the layers a person has switched on.
class Almanac {
  /// Any of: national, orthodox, islamic, cultural.
  final Set<String> layers;
  final int hijriAdjust;
  Almanac({
    this.layers = const {'national', 'orthodox', 'islamic', 'cultural'},
    this.hijriAdjust = 0,
  });

  final _years = <int, List<Holiday>>{};

  /// All holidays of an Ethiopian year, in date order. Public holidays are
  /// always included: they affect everyone, whichever layers are on.
  List<Holiday> holidaysOf(int year) => _years.putIfAbsent(year, () {
    final easter = easterJdn(year);
    final first = EthDate(year, 1, 1).jdn, next = EthDate(year + 1, 1, 1).jdn;
    final out = <Holiday>[];
    for (final h in CalendarData.instance.holidays) {
      if (!h.isPublic && !layers.contains(h.category)) continue;
      switch (h.rule) {
        case 'fixed':
          out.add(Holiday(h, EthDate(year, h.month, h.day).jdn));
        case 'genna':
          out.add(Holiday(h, EthDate(year, 4, gennaDay(year)).jdn));
        case 'easter':
          out.add(Holiday(h, easter + h.offset));
        case 'irreecha':
          // Hora Arsadi: the Sunday that falls in Meskerem 22-28.
          final from = EthDate(year, 1, 22);
          out.add(Holiday(h, from.jdn + (7 - from.weekday)));
        case 'hijri':
          final start = HijriDate.fromJdn(first, adjust: hijriAdjust);
          if (start == null) break;
          for (var y = start.year; y <= start.year + 2; y++) {
            final j = HijriDate.toJdn(y, h.month, h.day, adjust: hijriAdjust);
            if (j != null && j >= first && j < next) out.add(Holiday(h, j));
          }
      }
    }
    // On a shared day, days off come first and then the order of the data file,
    // so the app and the widgets always name the same one.
    final order = {for (final (i, h) in out.indexed) h: i};
    return out..sort((a, b) {
      if (a.jdn != b.jdn) return a.jdn - b.jdn;
      if (a.def.isPublic != b.def.isPublic) return a.def.isPublic ? -1 : 1;
      return order[a]! - order[b]!;
    });
  });

  List<Holiday> on(EthDate d) =>
      holidaysOf(d.year).where((h) => h.jdn == d.jdn).toList();

  /// The next holidays from [from] onward, inclusive.
  List<Holiday> upcoming(EthDate from, {int count = 3, bool publicOnly = false}) =>
      [...holidaysOf(from.year), ...holidaysOf(from.year + 1)]
          .where((h) => h.jdn >= from.jdn && (!publicOnly || h.def.isPublic))
          .take(count)
          .toList();

  /// The long fasts of an Ethiopian year.
  List<FastSeason> fastSeasons(int year) {
    final easter = easterJdn(year);
    int at(int m, int d) => EthDate(year, m, d).jdn;
    return [
      if (layers.contains('orthodox')) ...[
        FastSeason('nativity', at(3, year % 4 == 0 ? 14 : 15), at(4, gennaDay(year)) - 1),
        FastSeason('nineveh', easter - 69, easter - 67),
        FastSeason('lent', easter - 55, easter - 1),
        FastSeason('apostles', easter + 50, at(11, 4)),
        FastSeason('filseta', at(12, 1), at(12, 15)),
      ],
      if (layers.contains('islamic'))
        for (final h in holidaysOf(year).where((h) => h.def.id == 'ramadan'))
          FastSeason('ramadan', h.jdn, h.jdn - 1 + _ramadanLength(h.jdn)),
    ]..sort((a, b) => a.start - b.start);
  }

  int _ramadanLength(int jdn) {
    final h = HijriDate.fromJdn(jdn, adjust: hijriAdjust)!;
    return HijriDate.daysInMonth(h.year, h.month);
  }

  /// The fast in force on [d], or null.
  FastDay? fastOn(EthDate d) {
    final j = d.jdn;
    // An Islamic year can start its Ramadan in the previous Ethiopian year.
    for (final y in [d.year, d.year - 1]) {
      for (final s in fastSeasons(y)) {
        if (j >= s.start && j <= s.end) {
          return FastDay(s.id, j - s.start + 1, s.end - s.start + 1);
        }
      }
    }
    if (!layers.contains('orthodox')) return null;
    if (d.month == 5 && d.day == 10) return const FastDay('gahad', 1, 1);
    if (d.weekday != 3 && d.weekday != 5) return null;
    // No Wednesday or Friday fast from Easter to Pentecost, or on the feasts.
    final e = easterJdn(d.year);
    if (j >= e && j < e + 50) return null;
    if (d.month == 4 && d.day == gennaDay(d.year)) return null;
    if (d.month == 5 && d.day == 11) return null;
    return const FastDay('weekly', 1, 1);
  }

  /// The long fast that starts next after [d].
  FastSeason? nextFastSeason(EthDate d) {
    for (final y in [d.year, d.year + 1]) {
      for (final s in fastSeasons(y)) {
        if (s.start > d.jdn) return s;
      }
    }
    return null;
  }
}
