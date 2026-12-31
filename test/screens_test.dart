import 'package:zare/app/app_state.dart';
import 'package:zare/core/calendar/calendar_data.dart';
import 'package:zare/core/calendar/eth_date.dart';
import 'package:zare/main.dart';
import 'package:zare/screens/event_editor.dart';
import 'package:zare/screens/greeting_screen.dart';
import 'package:zare/screens/settings_screen.dart';
import 'package:zare/tools/almanac_screens.dart';
import 'package:zare/tools/converter.dart';
import 'package:zare/tools/date_math.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Opens every screen in every language on a small phone with large text. Any
/// overflow or exception fails the test.
void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await CalendarData.load();
    for (final (family, file) in [('Flex', 'RobotoFlex-Regular'), ('EthiopicSans', 'NotoSansEthiopic-VF'), ('EthiopicSerif', 'NotoSerifEthiopic-VF')]) {
      await (FontLoader(family)..addFont(rootBundle.load('assets/fonts/$file.ttf'))).load();
    }
  });

  Future<AppState> start(WidgetTester tester, String lang, {bool onboarded = true, bool dark = false, bool geez = false, Size size = const Size(360, 640)}) async {
    SharedPreferences.setMockInitialValues({});
    tester.view
      ..devicePixelRatio = 2
      ..physicalSize = size * 2;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final app = await AppState.load();
    app.update((s) {
      s
        ..lang = lang
        ..onboarded = onboarded
        ..geez = geez
        ..themeMode = dark ? ThemeMode.dark : ThemeMode.light;
    });
    await tester.pumpWidget(ChangeNotifierProvider.value(value: app, child: const ZareApp()));
    await tester.pump(const Duration(seconds: 2));
    return app;
  }

  const phone = Size(360, 640), open = Size(720, 720), side = Size(740, 360);
  for (final (lang, size) in [('am', phone), ('om', phone), ('ti', phone), ('en', phone), ('am', open), ('om', side), ('en', open)]) {
    testWidgets('tabs and tools in $lang at ${size.width.toInt()}x${size.height.toInt()}', (tester) async {
      final app = await start(tester, lang, dark: lang == 'om', geez: lang == 'ti', size: size);
      app.saveEvent(CalEvent(id: '1', title: 'A birthday with quite a long name to fit on one line', date: app.today, repeat: 'yearly', time: 90, pinned: true));
      final bar = size == phone ? find.byType(NavigationDestination) : find.descendant(of: find.byType(NavigationRail), matching: find.byType(Text));
      for (var i = 0; i < 4; i++) {
        await tester.tap(bar.at(i));
        await tester.pump(const Duration(seconds: 1));
        for (final s in tester.stateList<ScrollableState>(find.byType(Scrollable))) {
          if (s.widget.axis == Axis.vertical && s.position.maxScrollExtent > 0) s.position.jumpTo(s.position.maxScrollExtent);
        }
        await tester.pump(const Duration(milliseconds: 500));
      }
      final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
      for (final page in <Widget>[
        const EventsScreen(), HolidaysScreen(onOpenDay: (_) {}), const ConverterScreen(), const GreetingScreen(), const BahireHasabScreen(),
        const AgeScreen(), const BetweenScreen(), const GeezScreen(), const SettingsScreen(),
      ]) {
        nav.push(MaterialPageRoute(builder: (_) => page));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(find.byType(page.runtimeType), findsOneWidget);
        nav.pop();
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      }
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 2));
    });
  }

  testWidgets('unfolding keeps the month that was open', (tester) async {
    final app = await start(tester, 'en');
    await tester.tap(find.byType(NavigationDestination).at(1));
    await tester.pump(const Duration(seconds: 1));
    await tester.drag(find.byType(PageView), const Offset(-300, 0));
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 5));
    final next = app.month(app.today.month % 13 + 1);
    expect(find.text(next), findsWidgets);
    for (final s in [open, phone]) {
      tester.view.physicalSize = s * 2;
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(next), findsWidgets);
      expect(tester.widget<PageView>(find.byType(PageView)).controller!.page! % 13 + 1, app.today.month % 13 + 1);
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  for (final (lang, name, size) in [('am', 'አማርኛ', phone), ('om', 'Afaan Oromoo', phone), ('ti', 'ትግርኛ', open), ('en', 'English', side)]) {
    testWidgets('first run in $lang at ${size.width.toInt()}x${size.height.toInt()}', (tester) async {
      final app = await start(tester, lang == 'en' ? 'am' : 'en', onboarded: false, size: size);
      await tester.scrollUntilVisible(find.text(name), 60, scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first);
      await tester.pump();
      await tester.tap(find.text(name));
      await tester.pump();
      expect(app.lang, lang);
      for (var i = 0; i < 3; i++) {
        expect(app.onboarded, isFalse);
        await tester.tap(find.byType(FilledButton));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(seconds: 1));
      }
      expect(app.onboarded, isTrue);
      expect(find.byType(NavigationBar), size == phone ? findsOneWidget : findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 2));
    });
  }

  testWidgets('back returns to the previous step of the first run', (tester) async {
    final app = await start(tester, 'en', onboarded: false);
    await tester.tap(find.byType(FilledButton));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(app.t('onbWidgets')), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(app.t('chooseLanguage')), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  test('events repeat on the Ethiopian calendar', () {
    final e = CalEvent(id: 'x', title: '', date: EthDate(2011, 13, 6), repeat: 'yearly');
    // Born on Pagume 6: marked on Pagume 5 in ordinary years.
    expect(EthDate.fromJdn(e.nextOn(EthDate(2012, 1, 1).jdn)!), EthDate(2012, 13, 5));
    expect(EthDate.fromJdn(e.nextOn(EthDate(2015, 1, 1).jdn)!), EthDate(2015, 13, 6));
    final m = CalEvent(id: 'y', title: '', date: EthDate(2019, 1, 30), repeat: 'monthly');
    expect(EthDate.fromJdn(m.nextOn(EthDate(2019, 13, 1).jdn)!), EthDate(2020, 1, 30));
  });
}
