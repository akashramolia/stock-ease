import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'data/db.dart';
import 'screens/home_shell.dart';
import 'screens/welcome_screen.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
  ));
  await Db.I.init();
  runApp(const StockEaseApp());
}

class StockEaseApp extends StatelessWidget {
  const StockEaseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Map<String, String>>(
      valueListenable: Db.I.settings,
      builder: (context, s, _) {
        final setupDone = s['setup_done'] == '1';
        return MaterialApp(
          title: 'StockEase',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(),
          home: setupDone ? const HomeShell() : const WelcomeScreen(),
        );
      },
    );
  }
}
