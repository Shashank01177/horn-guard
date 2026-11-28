import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'models/app_config.dart';
import 'screens/home_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/triggers_screen.dart';
import 'services/custom_trigger_service.dart';

class HornGuardApp extends StatelessWidget {
  const HornGuardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppConfig()..loadFromPrefs()),
        ChangeNotifierProvider(create: (_) => CustomTriggerService()..loadTriggers()),
      ],
      child: MaterialApp(
        title: 'Horn Guard',
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark().copyWith(
          colorScheme: const ColorScheme.dark(
            primary: Colors.redAccent,
            secondary: Colors.orangeAccent,
          ),
          useMaterial3: true,
        ),
        home: const HomeScreen(),
        routes: {
          '/settings': (_) => const SettingsScreen(),
          '/triggers': (_) => const TriggersScreen(),
        },
      ),
    );
  }
}
