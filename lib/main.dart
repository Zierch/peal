import 'package:flutter/material.dart';

import 'db.dart';
import 'home_page.dart';
import 'notifications.dart';
import 'prefs.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = await ReminderDb.open();
  final prefs = await Prefs.load();
  final notifier = await Notifier.init();
  // Only the notification permission is asked on launch. Exact alarms are a
  // separate grant that opens system Settings, so the battery guide asks for it.
  await notifier.requestNotificationsPermission();
  runApp(PealApp(db: db, notifier: notifier, prefs: prefs));
}

class PealApp extends StatelessWidget {
  const PealApp({
    super.key,
    required this.db,
    required this.notifier,
    required this.prefs,
  });

  final ReminderDb db;
  final Notifier notifier;
  final Prefs prefs;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Peal',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: ThemeMode.system,
        home: HomePage(db: db, notifier: notifier, prefs: prefs),
      );
}