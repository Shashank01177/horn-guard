import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'screens/settings_screen.dart';

class HornGuardApp extends StatelessWidget {
  const HornGuardApp({super.key});

  static const String homeRoute = '/';
  static const String settingsRoute = '/settings';

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Horn Guard',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
          brightness: Brightness.dark,
        ),
      ),
      initialRoute: homeRoute,
      routes: <String, WidgetBuilder>{
        homeRoute: (BuildContext context) => const HomeScreen(),
        settingsRoute: (BuildContext context) => const SettingsScreen(),
      },
    );
  }
}
