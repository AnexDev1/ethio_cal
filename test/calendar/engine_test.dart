import 'dart:convert';
import 'dart:io';

import 'package:zare/core/calendar/almanac.dart';
import 'package:zare/core/calendar/bahire_hasab.dart';
import 'package:zare/core/calendar/calendar_data.dart';
import 'package:zare/core/calendar/eth_date.dart';
import 'package:zare/core/calendar/hijri.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(
    () => CalendarData.parse(File('assets/data/calendar.json').readAsStringSync()),
  );

  test('matches ICU for Ethiopian and Umm al-Qura dates, 1900-2100', () {
    final rows = jsonDecode(File('test/fixtures/icu_dates.json').readAsStringSync()) as List;
    expect(rows.length, greaterThan(700));
    for (final r in rows.cast<List>()) {
      final jdn = gregorianToJdn(r[0], r[1], r[2]);
      final e = EthDate(r[3], r[4], r[5]);
      expect(EthDate.fromJdn(jdn), e, reason: '$r');
      expect(e.jdn, jdn, reason: '$r');
      expect(weekdayOfJdn(jdn), DateTime.utc(r[0], r[1], r[2]).weekday);
      if (r.length > 6) {
        final h = HijriDate.fromJdn(jdn)!;
        expect([h.year, h.month, h.day], r.sublist(6), reason: '$r');
        expect(HijriDate.toJdn(h.year, h.month, h.day), jdn);
      }
    }
  });

  test('Bahire Hasab agrees with the Julian computus for 600 years', () {
    for (var y = 1600; y < 2200; y++) {
      expect(BahireHasab(y).fasika.jdn, easterJdn(y), reason: 'year $y');
      expect(BahireHasab(y).fasika.weekday, 7);
      expect(BahireHasab(y).nineveh.weekday, 1);
    }
  });

  test('known holiday dates', () {
    final a = Almanac();
    String g(String id, int year) {
      final d = a.holidaysOf(year).firstWhere((h) => h.def.id == id).date.gregorian;
      return '${d.year}-${d.month}-${d.day}';
    }

    expect(g('fasika', 2016), '2024-5-5');
    expect(g('fasika', 2017), '2025-4-20');
    expect(g('fasika', 2018), '2026-4-12');
    for (final y in [2015, 2016, 2017, 2018, 2019, 2020]) {
      expect(g('genna', y), '${y + 8}-1-7');
      expect(g('adwa', y), '${y + 8}-3-2');
      expect(g('labour', y), '${y + 8}-5-1');
      expect(g('patriots', y), '${y + 8}-5-5');
    }
    expect(g('timket', 2016), '2024-1-20');
    expect(g('timket', 2017), '2025-1-19');
    expect(g('eidfitr', 2016), '2024-4-10');
    expect(g('eidfitr', 2017), '2025-3-30');
    expect(g('eidadha', 2017), '2025-6-6');
    expect(g('irreecha', 2013), '2020-10-4');
    expect(g('irreecha', 2014), '2021-10-3');
    expect(g('irreecha', 2016), '2023-10-8');
    expect(g('irreecha', 2018), '2025-10-5');
    expect(g('irreecha', 2019), '2026-10-4');
  });

  test('fasting rules', () {
    final a = Almanac(layers: {'orthodox'});
    for (var y = 2010; y < 2030; y++) {
      final e = easterJdn(y);
      final lent = a.fastOn(EthDate.fromJdn(e - 55))!;
      expect([lent.id, lent.day, lent.total], ['lent', 1, 55]);
      expect(a.fastOn(EthDate.fromJdn(e - 1))!.day, 55);
      for (var i = 0; i < 50; i++) {
        expect(a.fastOn(EthDate.fromJdn(e + i)), isNull);
      }
      expect(a.fastOn(EthDate.fromJdn(e + 50))!.id, 'apostles');
      expect(a.fastOn(EthDate(y, 4, gennaDay(y))), isNull);
      final nativity = a.fastSeasons(y).firstWhere((s) => s.id == 'nativity');
      expect(nativity.end - nativity.start + 1, 44);
    }
    expect(Almanac(layers: {'national'}).fastOn(const EthDate(2019, 4, 22)), isNull);
  });

  test('layers hide optional days but never public holidays', () {
    final ids = Almanac(layers: {}).holidaysOf(2018).map((h) => h.def.id).toSet();
    expect(ids, containsAll(['timket', 'mawlid', 'eidfitr', 'adwa', 'fasika']));
    expect(ids, isNot(contains('buhe')));
  });

  test('Ge\'ez numerals', () {
    const known = {
      1: '፩', 10: '፲', 22: '፳፪', 100: '፻', 123: '፻፳፫', 1000: '፲፻',
      1888: '፲፰፻፹፰', 2019: '፳፻፲፱', 10000: '፼', 7519: '፸፭፻፲፱',
    };
    known.forEach((n, s) => expect(toGeez(n), s));
    for (var n = 1; n < 120000; n += 7) {
      expect(fromGeez(toGeez(n)), n, reason: '$n ${toGeez(n)}');
    }
    expect(fromGeez('12'), isNull);
  });

  test('Ethiopian clock', () {
    EthTime t(int h, int m) => EthTime.fromMinutes(h * 60 + m);
    expect([t(6, 0).label, t(6, 0).period], ['12:00', 0]);
    expect([t(7, 5).label, t(7, 5).period], ['1:05', 0]);
    expect([t(12, 0).label, t(12, 0).period], ['6:00', 1]);
    expect([t(18, 30).label, t(18, 30).period], ['12:30', 2]);
    expect([t(0, 0).label, t(0, 0).period], ['6:00', 3]);
    for (var m = 0; m < 1440; m++) {
      expect(EthTime.fromMinutes(m).minutes, m);
    }
  });

  test('month arithmetic and ages', () {
    expect(const EthDate(2019, 1, 30).addMonths(-1), const EthDate(2018, 13, 5));
    expect(const EthDate(2015, 13, 6).addMonths(13), const EthDate(2016, 13, 5));
    final age = ethiopianAge(const EthDate(1990, 5, 11), const EthDate(2019, 4, 22));
    expect([age.years, age.months, age.days], [28, 12, 11]);
    final exact = ethiopianAge(const EthDate(2000, 1, 1), const EthDate(2019, 1, 1));
    expect([exact.years, exact.months, exact.days], [19, 0, 0]);
  });
}
