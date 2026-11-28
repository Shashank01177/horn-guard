import 'package:flutter/material.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:provider/provider.dart';

import 'package:horn_stopper/app.dart';
import 'package:horn_stopper/models/app_config.dart';
import 'package:horn_stopper/services/background_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterForegroundTask.initCommunicationPort();
  BackgroundService.initializeService();

  final appConfig = AppConfig();
  await appConfig.loadFromPrefs();

  runApp(
    ChangeNotifierProvider<AppConfig>(
      create: (_) => appConfig,
      child: const HornGuardApp(),
    ),
  );
}
