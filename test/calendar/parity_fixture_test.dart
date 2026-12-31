import 'dart:io';

import 'package:zare/core/calendar/almanac.dart';
import 'package:zare/core/calendar/calendar_data.dart';
import 'package:zare/core/calendar/eth_date.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pins the almanac to test/fixtures/app_almanac.txt, which the Android unit
/// test also checks. Set UPDATE_FIXTURES=1 to rewrite it after a rule change.
void main() {
  test('almanac matches the fixture shared with the Android widgets', () {
    CalendarData.parse(File('assets/data/calendar.json').readAsStringSync());
    final a = Almanac();
    final sb = StringBuffer();
    final from = const EthDate(2008, 1, 1).jdn, to = const EthDate(2032, 1, 1).jdn;
    for (var j = from; j < to; j++) {
      final f = a.fastOn(EthDate.fromJdn(j));
      final n = a.nextFastSeason(EthDate.fromJdn(j));
      sb.writeln(
        '$j|${EthDate.fromJdn(j)}|${a.on(EthDate.fromJdn(j)).map((h) => h.def.id).join(',')}'
        '|${f == null ? '-' : '${f.id}:${f.day}/${f.total}'}|${n == null ? null : '${n.id}@${n.start}'}|${toGeez(j)}',
      );
    }
    final file = File('test/fixtures/app_almanac.txt');
    if (Platform.environment['UPDATE_FIXTURES'] == '1') file.writeAsStringSync('$sb');
    expect('$sb', file.readAsStringSync());
  });
}
