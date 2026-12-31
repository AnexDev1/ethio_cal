import 'package:flutter/material.dart';

import '../app/app_state.dart';
import '../app/native.dart';
import '../app/theme.dart';
import '../core/calendar/eth_date.dart';
import 'calendar_screen.dart';
import 'event_editor.dart';
import 'more_screen.dart';
import 'studio_screen.dart';
import 'today_screen.dart';

class Shell extends StatefulWidget {
  const Shell({super.key, required this.onMonth});

  /// Tells the app which month's colour to wear.
  final ValueChanged<int> onMonth;
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  final _calendar = GlobalKey<CalendarScreenState>(), _tabs = GlobalKey();
  int _tab = 0;
  int _calendarMonth = 0;

  @override
  void initState() {
    super.initState();
    _calendarMonth = context.appRead.today.month;
    Native.onOpen(_route);
    Native.initialRoute().then((r) => r == null ? null : _route(r));
  }

  void _route(String r) {
    if (!mounted) return;
    Navigator.popUntil(context, (route) => route.isFirst);
    switch (r) {
      case 'calendar':
        _openDay(context.appRead.today);
      case 'events':
        Navigator.push(context, MaterialPageRoute(builder: (_) => const EventsScreen()));
      default:
        _select(0);
    }
  }

  void _select(int i) {
    setState(() => _tab = i);
    widget.onMonth(i == 1 ? _calendarMonth : context.appRead.today.month);
  }

  void _openDay(EthDate d) {
    _select(1);
    WidgetsBinding.instance.addPostFrameCallback((_) => _calendar.currentState?.open(d));
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app, wide = context.wide;
    final places = [
      (Icons.wb_sunny_outlined, Icons.wb_sunny_rounded, app.t('today')),
      (Icons.calendar_month_outlined, Icons.calendar_month_rounded, app.t('calendar')),
      (Icons.widgets_outlined, Icons.widgets_rounded, app.t('widgets')),
      (Icons.apps_outlined, Icons.apps_rounded, app.t('more')),
    ];
    return PopScope(
      canPop: _tab == 0,
      onPopInvokedWithResult: (did, _) => did ? null : _select(0),
      child: Scaffold(
        body: Row(children: [
          if (wide)
            ColoredBox(
              color: context.tone.surface,
              child: SafeArea(
                right: false,
                child: NavigationRail(selectedIndex: _tab, onDestinationSelected: _select, destinations: [
                  for (final (icon, on, label) in places) NavigationRailDestination(icon: Icon(icon), selectedIcon: Icon(on), label: Text(label), padding: const EdgeInsets.symmetric(vertical: 6)),
                ]),
              ),
            ),
          // The key keeps every tab as it was when a phone is folded or turned.
          Expanded(child: IndexedStack(key: _tabs, index: _tab, children: [
          TodayScreen(onOpenDay: _openDay),
          CalendarScreen(key: _calendar, onMonth: (m) {
            _calendarMonth = m;
            if (_tab == 1) widget.onMonth(m);
          }),
          StudioScreen(active: _tab == 2),
          MoreScreen(onOpenDay: _openDay),
          ])),
        ]),
        bottomNavigationBar: wide ? null : NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: _select,
          destinations: [for (final (icon, on, label) in places) NavigationDestination(icon: Icon(icon), selectedIcon: Icon(on), label: label)],
        ),
      ),
    );
  }
}
