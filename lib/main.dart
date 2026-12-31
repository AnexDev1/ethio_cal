import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'app/app_state.dart';
import 'app/theme.dart';
import 'core/calendar/calendar_data.dart';
import 'screens/onboarding.dart';
import 'screens/shell.dart';
import 'screens/studio_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await CalendarData.load();
  final state = await AppState.load();
  state.syncNow();
  // WidgetConfigActivity starts the app on this route to edit a single widget.
  final configuring = WidgetsBinding.instance.platformDispatcher.defaultRouteName == '/widget-config';
  runApp(ChangeNotifierProvider.value(value: state, child: ZareApp(configuring: configuring)));
}

class ZareApp extends StatefulWidget {
  const ZareApp({super.key, this.configuring = false});
  final bool configuring;
  @override
  State<ZareApp> createState() => _ZareAppState();
}

class _ZareAppState extends State<ZareApp> {
  late int _month = context.read<AppState>().today.month;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    return MaterialApp(
      title: 'Zare',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Tone.light, _month),
      darkTheme: buildTheme(Tone.night, _month),
      themeMode: app.themeMode,
      // Flutter has no Oromo or Tigrinya of its own; its few built-in labels
      // use the nearest language that it does have.
      locale: Locale(app.lang == 'am' || app.lang == 'ti' ? 'am' : 'en'),
      supportedLocales: const [Locale('am'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: (Theme.of(context).brightness == Brightness.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(systemNavigationBarColor: Colors.transparent),
        // Very large text still has to leave room for seven days in a row.
        child: MediaQuery.withClampedTextScaling(maxScaleFactor: 1.35, child: child!)),
      onGenerateInitialRoutes: (_) => [
        MaterialPageRoute(builder: (_) => widget.configuring ? const WidgetConfigScreen() : _Home(onMonth: (m) => m == _month ? null : setState(() => _month = m))),
      ],
      onGenerateRoute: (_) => null,
    );
  }
}

class _Home extends StatelessWidget {
  const _Home({required this.onMonth});
  final ValueChanged<int> onMonth;
  @override
  Widget build(BuildContext context) => context.app.onboarded ? Shell(onMonth: onMonth) : const Onboarding();
}
