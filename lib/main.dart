import 'package:flutter/material.dart';

import 'db.dart';
import 'home_page.dart';
import 'notifications.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = await ReminderDb.open();
  final notifier = await Notifier.init();
  await notifier.requestPermissions();
  runApp(PealApp(db: db, notifier: notifier));
}

class PealApp extends StatelessWidget {
  const PealApp({super.key, required this.db, required this.notifier});

  final ReminderDb db;
  final Notifier notifier;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Peal',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: ThemeMode.system,
        home: HomePage(db: db, notifier: notifier),
      );
}