import 'package:flutter/material.dart';

import '../app/app_state.dart';
import '../app/native.dart';
import '../app/strings.dart';
import '../app/theme.dart';
import '../ui/common.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.app, t = context.tone;
    Widget block(String title, Widget child, {String? note}) => Padding(
      padding: const EdgeInsets.fromLTRB(gutter, 22, gutter, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: sans(14, w: 650, color: t.sub)),
        const SizedBox(height: 10),
        child,
        if (note != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(note, style: sans(13.5, color: t.sub, height: 1.4))),
      ]));
    Widget toggle(String title, bool v, ValueChanged<bool> on, {String? sub}) => SwitchListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: gutter),
      title: Text(title, style: sans(16, w: 600, color: t.text)),
      subtitle: sub == null ? null : Text(sub, style: sans(13.5, color: t.sub, height: 1.35)),
      value: v, onChanged: on);
    return Scaffold(
      appBar: AppBar(title: Text(app.t('settings'))),
      body: ListView(padding: const EdgeInsets.only(bottom: 40), children: [
        block(app.t('language'), Choice<String>(values: languageNames.keys.toList(), selected: app.lang, label: (l) => languageNames[l]!, onChanged: (l) => app.update((s) => s.lang = l))),
        block(app.t('appearance'), Segments<ThemeMode>(
          expand: true, values: ThemeMode.values, selected: app.themeMode,
          label: (m) => app.t(switch (m) { ThemeMode.system => 'system', ThemeMode.light => 'light', ThemeMode.dark => 'dark' }),
          onChanged: (m) => app.update((s) => s.themeMode = m))),
        const SizedBox(height: 10),
        toggle(app.t('geezNumerals'), app.geez, (v) => app.update((s) => s.geez = v), sub: '፩ ፪ ፫ ፬ ፭'),
        if (Native.available)
          toggle(app.t('statusDate'), app.statusDate, (v) async {
            final messenger = ScaffoldMessenger.of(context);
            if (v && !await Native.requestNotifications()) {
              messenger.showSnackBar(SnackBar(persist: false, content: Text(app.t('notifOff')), action: SnackBarAction(label: app.t('openSettings'), onPressed: Native.openNotificationSettings)));
              return;
            }
            app.update((s) => s.statusDate = v);
          }, sub: app.t('statusDateAbout')),
        if (Native.available)
          toggle(app.t('dynamicIcon'), app.dynamicIcon, (v) => app.update((s) => s.dynamicIcon = v), sub: app.t('dynamicIconAbout')),
        Padding(padding: const EdgeInsets.fromLTRB(gutter, 22, gutter, 4), child: Text(app.t('show'), style: sans(14, w: 650, color: t.sub))),
        for (final l in const ['orthodox', 'islamic', 'national', 'cultural']) LayerToggle(l),
        Padding(padding: const EdgeInsets.fromLTRB(gutter, 4, gutter, 0), child: Text(app.t('showNote'), style: sans(13.5, color: t.sub))),
        if (app.layers.contains('islamic'))
          block(app.t('hijriAdjust'), Segments<int>(expand: true, values: const [-1, 0, 1], selected: app.hijriAdjust, label: (v) => v > 0 ? '+$v' : '$v'.replaceFirst('-', '−'), onChanged: (v) => app.update((s) => s.hijriAdjust = v)), note: app.t('moonNote')),
        block(app.t('weekStart'), Segments<int>(expand: true, values: const [7, 1], selected: app.weekStart, label: (v) => app.weekdayShort(v), onChanged: (v) => app.update((s) => s.weekStart = v))),
        block(app.t('clockZone'), Segments<String>(expand: true, values: const ['device', 'addis'], selected: app.zone, label: app.t, onChanged: (v) => app.update((s) => s.zone = v))),
        const SizedBox(height: 40),
        Center(child: Image.asset('assets/icon/mark.png', width: 80, height: 80, excludeFromSemantics: true)),
        const SizedBox(height: 10),
        Text(app.lang == 'am' || app.lang == 'ti' ? 'ዛሬ' : 'Zare', textAlign: TextAlign.center, style: serif(24, color: t.text)),
        const SizedBox(height: 4),
        Text(app.t('openSource'), textAlign: TextAlign.center, style: sans(14, color: t.sub, height: 1.5)),
        const SizedBox(height: 4),
        Text('2.0.1', textAlign: TextAlign.center, style: sans(13, color: t.sub)),
      ]),
    );
  }
}

class LayerToggle extends StatelessWidget {
  const LayerToggle(this.layer, {super.key});
  final String layer;
  @override
  Widget build(BuildContext context) {
    final app = context.app;
    return SwitchListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: gutter),
      title: Text(app.t(layer), style: sans(16, w: 600, color: context.tone.text)),
      value: app.layers.contains(layer),
      onChanged: (v) => app.update((s) => s.layers = v ? {...s.layers, layer} : s.layers.difference({layer})));
  }
}
