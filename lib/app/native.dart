import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// A widget the launcher can place, as listed by Android.
class CatalogEntry {
  CatalogEntry(Map m)
    : id = m['id'],
      kind = m['kind'],
      theme = m['theme'],
      w = (m['w'] as int).toDouble(),
      h = (m['h'] as int).toDouble();
  final String id, kind, theme;
  final double w, h;
  WidgetStyle get defaultStyle => WidgetStyle(theme: theme);
}

class PlacedWidget {
  PlacedWidget(Map m)
    : widgetId = m['widgetId'],
      id = m['id'],
      style = m['style'] == null ? null : WidgetStyle.fromJson(jsonDecode(m['style']));
  final int widgetId;
  final String id;
  final WidgetStyle? style;
}

@immutable
class WidgetStyle {
  const WidgetStyle({required this.theme, this.opacity = 100, this.geez});
  WidgetStyle.fromJson(Map j) : theme = j['theme'], opacity = j['opacity'] ?? 100, geez = j['geez'];
  static const themes = ['light', 'dark', 'glassLight', 'glassDark', 'month', 'coffee', 'dynamic'];

  final String theme;

  /// Percent of the theme's own background opacity.
  final int opacity;

  /// Null follows the app setting.
  final bool? geez;
  WidgetStyle copyWith({String? theme, int? opacity, bool? geez}) => WidgetStyle(
    theme: theme ?? this.theme,
    opacity: opacity ?? this.opacity,
    geez: geez ?? this.geez,
  );
  String encode() => jsonEncode({'theme': theme, 'opacity': opacity, 'geez': geez});
}

/// The Android side: widgets, reminders and the status bar date.
class Native {
  static const _ch = MethodChannel('zare/native');
  static bool get available => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<T?> _call<T>(String method, [Object? args]) async {
    if (!available) return null;
    try {
      return await _ch.invokeMethod<T>(method, args);
    } on MissingPluginException {
      return null; // unit tests
    } on PlatformException catch (e) {
      debugPrint('native $method failed: ${e.message}');
      return null;
    }
  }

  static void onOpen(void Function(String route) f) => _ch.setMethodCallHandler((c) async {
    if (c.method == 'open') f(c.arguments as String);
  });

  static Future<String?> initialRoute() => _call('initialRoute');
  static Future<void> sync(Map<String, Object?> state) => _call('sync', jsonEncode(state));
  static Future<List<CatalogEntry>> catalog() async =>
      [for (final m in await _call<List>('catalog') ?? const []) CatalogEntry(m as Map)];
  static Future<List<PlacedWidget>> placed() async =>
      [for (final m in await _call<List>('placed') ?? const []) PlacedWidget(m as Map)];
  static Future<Uint8List?> preview(String id, WidgetStyle style, double w, double h, double scale) =>
      _call('preview', {'id': id, 'style': style.encode(), 'w': w, 'h': h, 'scale': scale});
  static Future<bool> pin(String id, WidgetStyle style) async =>
      await _call<bool>('pin', {'id': id, 'style': style.encode()}) ?? false;
  static Future<void> setStyle(int widgetId, WidgetStyle style) =>
      _call('setStyle', {'widgetId': widgetId, 'style': style.encode()});
  static Future<PlacedWidget?> configTarget() async {
    final m = await _call<Map>('configTarget');
    return m == null ? null : PlacedWidget(m);
  }

  static Future<void> configDone() => _call('configDone');
  static Future<bool> notificationsAllowed() async => await _call<bool>('notificationsAllowed') ?? true;
  static Future<bool> requestNotifications() async => await _call<bool>('requestNotifications') ?? true;
  static Future<void> openNotificationSettings() => _call('openNotificationSettings');
}
