import 'package:flutter/material.dart';

import '../app/app_state.dart';
import '../app/theme.dart';
import '../core/calendar/calendar_data.dart';
import '../core/calendar/eth_date.dart';
import '../ui/common.dart';
import '../ui/paint.dart';
import 'event_editor.dart';
import 'greeting_screen.dart';

/// Everything known about one day: holidays, fast, commemoration and events.
class DayDetails extends StatelessWidget {
  const DayDetails(this.date, {super.key, this.showEvents = true});
  final EthDate date;
  final bool showEvents;

  @override
  Widget build(BuildContext context) {
    final app = context.app, t = context.tone, jdn = date.jdn;
    final accent = t.monthInk(date.month);
    final holidays = app.almanac.on(date), fast = app.almanac.fastOn(date);
    final events = [for (final e in app.events) if (e.occursOn(jdn)) e]
      ..sort((a, b) => (a.time ?? -1) - (b.time ?? -1));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (final h in holidays)
        Padding(
          padding: const EdgeInsets.fromLTRB(gutter, 0, 8, 14),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(h.def.name.of(app.lang), style: serif(20, color: accent, height: 1.35)),
              if (h.def.isPublic) Text(app.t('publicHoliday'), style: sans(13.5, w: 650, color: t.text, height: 1.5)),
              if (h.def.about != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(h.def.about!.of(app.lang), style: sans(15, color: t.sub, height: 1.45))),
              if (h.def.isApproximate) Padding(padding: const EdgeInsets.only(top: 4), child: Text(app.t('moonNote'), style: sans(13, color: t.sub))),
            ])),
            if (h.def.greeting != null)
              IconButton(
                tooltip: app.t('greeting'),
                icon: Icon(Icons.ios_share_rounded, color: accent),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => GreetingScreen(initial: h))),
              ),
          ]),
        ),
      if (fast != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(gutter, 0, gutter, 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(app.fastLabel(fast), style: sans(16, w: 650, color: t.text))),
              if (fast.isSeason) Text(app.t('dayOf', {'a': app.num(fast.day), 'b': app.num(fast.total)}), style: sans(14, color: t.sub)),
            ]),
            if (fast.isSeason) ...[const SizedBox(height: 8), DayDots(total: fast.total, done: fast.day, color: accent)],
          ]),
        ),
      if (app.layers.contains('orthodox') && date.month <= 12)
        Padding(
          padding: const EdgeInsets.fromLTRB(gutter, 0, gutter, 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(app.t('saintToday'), style: sans(13, color: t.sub)),
            const SizedBox(height: 2),
            Text(CalendarData.instance.saints[date.day - 1].of(app.lang), style: sans(16, w: 650, color: t.text, height: 1.4)),
          ]),
        ),
      if (showEvents) for (final e in events) EventRow(e, jdn: jdn),
    ]);
  }
}

class EventRow extends StatelessWidget {
  const EventRow(this.event, {super.key, required this.jdn, this.showDate = false});
  final CalEvent event;
  final int jdn;
  final bool showDate;
  @override
  Widget build(BuildContext context) {
    final app = context.app, d = EthDate.fromJdn(jdn);
    final when = [
      if (showDate) '${app.weekday(d)}, ${app.short(d)}',
      event.time == null ? (showDate ? null : app.t('allDay')) : app.time(event.time!),
      if (event.repeat != 'none') app.t(event.repeat),
    ].nonNulls.join('  ·  ');
    return RowTile(
      onTap: () => editEvent(context, event: event),
      leading: DayBadge(text: app.num(d.day), color: Color(event.color)),
      title: event.title,
      subtitle: when,
      trailing: showDate ? Text(app.relative(jdn - app.today.jdn), style: sans(13.5, w: 600, color: context.tone.sub)) : null,
    );
  }
}
