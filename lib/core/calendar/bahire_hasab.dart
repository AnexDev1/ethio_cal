import 'eth_date.dart';

/// ባሕረ ሐሳብ, the traditional computus that fixes the movable fasts and feasts.
class BahireHasab {
  final int year;
  const BahireHasab(this.year);

  /// Years since creation.
  int get ameteAlem => 5500 + year;

  /// Index into the evangelist names: 0 John, 1 Matthew, 2 Mark, 3 Luke.
  int get evangelist => ameteAlem % 4;

  /// መደብ, position in the 19-year moon cycle.
  int get medeb => ameteAlem % 19;
  int get wenber => medeb == 0 ? 18 : medeb - 1;
  int get abektie => wenber * 11 % 30;
  int get metqi => wenber == 0 ? 30 : wenber * 19 % 30;

  /// Above 14 metqi falls in Meskerem, below it in Tikimt.
  EthDate get metqiDate => EthDate(year, metqi > 14 ? 1 : 2, metqi);

  /// የዕለት ተውሳክ, the weekday's addition.
  int get tewsak => const {6: 8, 7: 7, 1: 6, 2: 5, 3: 4, 4: 3, 5: 2}[metqiDate.weekday]!;
  int get mebajaHamer => (metqi + tewsak) % 30 == 0 ? 30 : (metqi + tewsak) % 30;

  EthDate get nineveh {
    final raw = metqi + tewsak;
    final month = metqi > 14 ? (raw > 30 ? 6 : 5) : 6;
    return EthDate(year, month, mebajaHamer);
  }

  EthDate get abiyTsom => nineveh.addDays(14);
  EthDate get debreZeit => nineveh.addDays(41);
  EthDate get hosanna => nineveh.addDays(62);
  EthDate get siklet => nineveh.addDays(67);
  EthDate get fasika => nineveh.addDays(69);
  EthDate get rikbeKahnat => nineveh.addDays(93);
  EthDate get erget => nineveh.addDays(108);
  EthDate get peraklitos => nineveh.addDays(118);
  EthDate get tsomeHawaryat => nineveh.addDays(119);
  EthDate get tsomeDihnet => nineveh.addDays(121);
}

/// Easter by the Julian computus. Independent of [BahireHasab]; the two are
/// tested against each other.
int easterJdn(int ethYear) {
  final y = ethYear + 8;
  final a = y % 4, b = y % 7, c = y % 19;
  final d = (19 * c + 15) % 30, e = (2 * a + 4 * b - d + 34) % 7;
  return julianToJdn(y, (d + e + 114) ~/ 31, (d + e + 114) % 31 + 1);
}
