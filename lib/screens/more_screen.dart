import 'package:flutter/material.dart';

import '../app/app_state.dart';
import '../app/theme.dart';
import '../core/calendar/eth_date.dart';
import '../tools/almanac_screens.dart';
import '../tools/converter.dart';
import '../tools/date_math.dart';
import '../ui/common.dart';
import 'event_editor.dart';
import 'greeting_screen.dart';
import 'settings_screen.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key, required this.onOpenDay});
  final ValueChanged<EthDate> onOpenDay;
  @override
  Widget build(BuildContext context) {
    final app = context.app, t = context.tone;
    // Each tool wears a month's colour, in calendar order.
    final items = <(String, String, IconData, Widget Function())>[
      ('events', 'eventsAbout', Icons.event_available_rounded, () => const EventsScreen()),
      ('holidays', 'holidaysAbout', Icons.celebration_rounded, () => HolidaysScreen(onOpenDay: onOpenDay)),
      ('converter', 'converterAbout', Icons.sync_alt_rounded, () => const ConverterScreen()),
      ('greeting', 'greetingAbout', Icons.local_florist_rounded, () => const GreetingScreen()),
      ('bahire', 'bahireAbout', Icons.auto_stories_rounded, () => const BahireHasabScreen()),
      ('age', 'ageAbout', Icons.cake_rounded, () => const AgeScreen()),
      ('between', 'betweenAbout', Icons.straighten_rounded, () => const BetweenScreen()),
      ('geezTool', 'geezAbout', Icons.translate_rounded, () => const GeezScreen()),
    ];
    void go(Widget Function() b) => Navigator.push(context, MaterialPageRoute(builder: (_) => b()));
    return SafeArea(
      bottom: false,
      child: ListView(padding: const EdgeInsets.only(bottom: 40), children: [
        Padding(padding: const EdgeInsets.fromLTRB(gutter, 20, gutter, 12), child: Text(app.t('more'), style: serif(34, color: t.text))),
        for (final (i, (title, about, icon, page)) in items.indexed)
          RowTile(
            onTap: () => go(page),
            leading: _ToolIcon(icon, t.monthFill(i + 1)),
            title: app.t(title),
            subtitle: app.t(about)),
        const Padding(padding: EdgeInsets.symmetric(horizontal: gutter, vertical: 8), child: Divider()),
        RowTile(onTap: () => go(() => const SettingsScreen()), leading: _ToolIcon(Icons.tune_rounded, t.text), title: app.t('settings'), subtitle: app.t('settingsAbout')),
      ]),
    );
  }
}

class _ToolIcon extends StatelessWidget {
  const _ToolIcon(this.icon, this.color);
  final IconData icon;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    width: 46, height: 46,
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(14)),
    child: Icon(icon, size: 24, color: onColor(color)));
}
