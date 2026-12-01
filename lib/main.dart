import 'package:flutter/material.dart';

import 'db.dart';
import 'home_page.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = await ReminderDb.open();
  runApp(PealApp(db: db));
}

class PealApp extends StatelessWidget {
  const PealApp({super.key, required this.db});

  final ReminderDb db;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Peal',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        themeMode: ThemeMode.system,
        home: HomePage(db: db),
      );
}