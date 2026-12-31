import 'package:flutter/material.dart';

import '../app/app_state.dart';
import '../app/native.dart';
import '../app/theme.dart';
import '../core/calendar/calendar_data.dart';
import '../core/calendar/eth_date.dart';
import '../ui/common.dart';
import 'day_details.dart';

Future<void> editEvent(BuildContext context, {CalEvent? event, EthDate? date, String? title, String? repeat}) =>
    Navigator.push(context, MaterialPageRoute(fullscreenDialog: true, builder: (_) => EventEditor(event: event, date: date, title: title, repeat: repeat)));

class EventEditor extends StatefulWidget {
  const EventEditor({super.key, this.event, this.date, this.title, this.repeat});
  final CalEvent? event;
  final EthDate? date;
  final String? title, repeat;
  @override
  State<EventEditor> createState() => _EventEditorState();
}

class _EventEditorState extends State<EventEditor> {
  late final _title = TextEditingController(text: widget.event?.title ?? widget.title);
  late EthDate date = widget.event?.date ?? widget.date ?? context.appRead.today;
  late int? time = widget.event?.time;
  late String repeat = widget.event?.repeat ?? widget.repeat ?? 'none';
  late int? remind = widget.event == null ? 0 : widget.event!.remind;
  late int color = widget.event?.color ?? CalendarData.instance.monthColors[date.month - 1].toARGB32();
  late bool pinned = widget.event?.pinned ?? false;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final app = context.appRead, messenger = ScaffoldMessenger.of(context), nav = Navigator.of(context);
    app.saveEvent(CalEvent(
      id: widget.event?.id ?? '${DateTime.now().microsecondsSinceEpoch}',
      title: _title.text.trim(), date: date, time: time, repeat: repeat, remind: remind, color: color, pinned: pinned));
    nav.pop();
    if (remind != null && !await Native.requestNotifications()) {
      messenger.showSnackBar(SnackBar(
        persist: false,
        content: Text(app.t('notifOff')),
        action: SnackBarAction(label: app.t('openSettings'), onPressed: Native.openNotificationSettings)));
    }
  }

  void _delete() {
    final app = context.appRead, messenger = ScaffoldMessenger.of(context), e = widget.event!;
    app.deleteEvent(e.id);
    Navigator.pop(context);
    messenger.showSnackBar(SnackBar(
        persist: false,
      content: Text(app.t('deleted')),
      action: SnackBarAction(label: app.t('undo'), onPressed: () => app.saveEvent(e))));
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app, t = context.tone;
    Widget label(String s) => Padding(padding: const EdgeInsets.only(top: 24, bottom: 10), child: Text(s, style: sans(14, w: 650, color: t.sub)));
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(tooltip: app.t('cancel'), icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(context)),
        title: Text(app.t(widget.event == null ? 'addEvent' : 'editEvent')),
        actions: [if (widget.event != null) IconButton(tooltip: app.t('delete'), icon: const Icon(Icons.delete_outline_rounded), onPressed: _delete), const SizedBox(width: 8)],
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(gutter, 8, gutter, 24), children: [
        TextField(
          controller: _title,
          autofocus: widget.event == null && widget.title == null,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
          style: sans(18, w: 600, color: t.text),
          decoration: InputDecoration(hintText: app.t('titleHint')),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        PickField(
          label: app.t('date'),
          value: '${app.weekday(date)}, ${app.full(date)}',
          detail: app.greg(date),
          onTap: () async {
            final d = await pickEthDate(context, date);
            if (d != null) setState(() => date = d);
          },
        ),
        const SizedBox(height: 4),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(app.t('allDay'), style: sans(16, w: 600, color: t.text)),
          value: time == null,
          onChanged: (v) => setState(() => time = v ? null : 9 * 60),
        ),
        if (time != null)
          PickField(
            label: app.t('time'),
            value: app.time(time!),
            detail: TimeOfDay(hour: time! ~/ 60, minute: time! % 60).format(context),
            onTap: () async {
              final m = await pickEthTime(context, time!);
              if (m != null) setState(() => time = m);
            },
          ),
        label(app.t('repeat')),
        Choice<String>(values: const ['none', 'daily', 'weekly', 'monthly', 'yearly'], selected: repeat, label: app.t, onChanged: (v) => setState(() => repeat = v)),
        if (Native.available) ...[
          label(app.t('remind')),
          Choice<int?>(values: const [null, 0, 60, 1440, 10080], selected: remind, label: (v) => app.t(v == null ? 'remindNone' : 'remind$v'), onChanged: (v) => setState(() => remind = v)),
          if (remind != null && time == null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(app.t('allDayRemind'), style: sans(13.5, color: t.sub, height: 1.4))),
        ],
        label(app.t('color')),
        Wrap(spacing: 4, runSpacing: 4, children: [
          for (final (i, c) in CalendarData.instance.monthColors.indexed)
            Semantics(
              button: true,
              selected: c.toARGB32() == color,
              label: app.month(i + 1),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => color = c.toARGB32()),
                child: SizedBox.square(dimension: 46, child: Center(child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: 36, height: 36,
                  decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(11), border: c.toARGB32() == color ? Border.all(color: t.text, width: 3) : null))))),
            ),
        ]),
        if (Native.available)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(app.t('pin'), style: sans(16, w: 600, color: t.text)),
              value: pinned,
              onChanged: (v) => setState(() => pinned = v),
            ),
          ),
      ]),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(16),
        child: Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
          child: FilledButton(onPressed: _title.text.trim().isEmpty ? null : _save, child: Text(app.t('save'))),
        ),
      ),
    );
  }
}

class EventsScreen extends StatelessWidget {
  const EventsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.app, t = context.tone, today = app.today.jdn;
    final rows = [for (final e in app.events) (e, e.nextOn(today))]
      ..sort((a, b) => (a.$2 ?? 1 << 40) - (b.$2 ?? 1 << 40));
    return Scaffold(
      appBar: AppBar(title: Text(app.t('events'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => editEvent(context), icon: const Icon(Icons.add_rounded), label: Text(app.t('addEvent'))),
      body: rows.isEmpty
          ? Center(child: Padding(
              padding: const EdgeInsets.fromLTRB(40, 0, 40, 100),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(app.t('noEvents'), textAlign: TextAlign.center, style: serif(21, color: t.text)),
                const SizedBox(height: 8),
                Text(app.t('noEventsHint'), textAlign: TextAlign.center, style: sans(15, color: t.sub, height: 1.5)),
              ])))
          : ListView(padding: const EdgeInsets.only(bottom: 100), children: [
              for (final (e, j) in rows) Opacity(opacity: j == null ? 0.55 : 1, child: EventRow(e, jdn: j ?? e.date.jdn, showDate: true)),
            ]),
    );
  }
}
