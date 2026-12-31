import 'package:zare/app/strings.dart';
import 'package:zare/core/calendar/calendar_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'dart:io';

void main() {
  test('every text exists in all four languages with the same placeholders', () {
    final hole = RegExp(r'\{\w+\}');
    for (final MapEntry(:key, value: all) in allStrings.entries) {
      for (final lang in languageNames.keys) {
        final s = translate(lang, key);
        expect(s.trim(), isNotEmpty, reason: '$key/$lang');
        expect(hole.allMatches(s).map((m) => m[0]).toSet(), hole.allMatches(translate('en', key)).map((m) => m[0]).toSet(), reason: '$key/$lang');
      }
      expect(all, isNotNull);
    }
  });

  test('every key used in the code is defined', () {
    final used = RegExp(r"\.t\('(\w+)'");
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
      for (final m in used.allMatches(f.readAsStringSync())) {
        expect(allStrings.containsKey(m[1]), isTrue, reason: '${f.path}: ${m[1]}');
      }
    }
  });

  test('calendar data has the right number of names in each language', () {
    CalendarData.parse(File('assets/data/calendar.json').readAsStringSync());
    final d = CalendarData.instance;
    for (final l in languageNames.keys) {
      expect(d.months[l], hasLength(13));
      expect(d.gregorianMonths[l], hasLength(12));
      expect(d.hijriMonths[l], hasLength(12));
      expect(d.weekdays[l], hasLength(7));
    }
  });
}
