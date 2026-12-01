import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/audio_trigger.dart';
import 'audio_classifier.dart';
import 'audio_controller.dart';
import 'audio_matcher.dart';
import 'microphone_service.dart';
import 'notification_service.dart';

@pragma('vm:entry-point')
void startCallback() {
  FlutterForegroundTask.setTaskHandler(HornGuardTaskHandler());
}

class HornGuardTaskHandler extends TaskHandler {
  MicrophoneService? _mic;
  AudioClassifier? _classifier;
  AudioController? _controller;
  AudioMatcher? _matcher;
  List<AudioTrigger> _triggers = [];
  double _hornSensitivity = 0.6;
  DateTime _lastTriggeredAt = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
    await NotificationService.initialize();

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? configJson = prefs.getString('horn_stopper_app_config');
    if (configJson != null && configJson.isNotEmpty) {
      try {
        final Map<String, dynamic> configMap =
            jsonDecode(configJson) as Map<String, dynamic>;
        _hornSensitivity =
            (configMap['hornSensitivity'] as num?)?.toDouble() ?? 0.6;
      } catch (_) {
        _hornSensitivity = 0.6;
      }
    }

    final String? triggersJson = prefs.getString('custom_triggers');
    if (triggersJson != null && triggersJson.isNotEmpty) {
      try {
        final List<dynamic> decoded = jsonDecode(triggersJson) as List<dynamic>;
        _triggers = decoded
            .map((dynamic e) => AudioTrigger.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        _triggers = [];
      }
    }

    _classifier = AudioClassifier();
    try {
      await _classifier!.loadModel();
    } catch (_) {
      // Continue with custom triggers even if TFLite model fails to load.
    }

    _controller = AudioController();
    _matcher = await AudioMatcher.create(_triggers);
    _mic = MicrophoneService();

    await _mic!.startListening((Float32List buffer) async {
      final now = DateTime.now();
      if (now.difference(_lastTriggeredAt) < const Duration(seconds: 4)) {
        return;
      }

      // Horn detection via YAMNet
      if (_classifier != null && _classifier!.isLoaded) {
        final double hornConf = _classifier!.classifyAudio(buffer);
        if (hornConf > _hornSensitivity) {
          _lastTriggeredAt = now;
          const reason = 'Horn detected nearby';
          await _controller!.pauseMediaPlayback(reason);
          FlutterForegroundTask.sendDataToMain({
            'type': 'horn',
            'name': 'Horn',
            'reason': reason,
            'timestamp': now.toIso8601String(),
          });
          return;
        }
      }

      // Custom voice/audio trigger detection
      if (_matcher != null && _triggers.isNotEmpty) {
        final AudioTrigger? match = await _matcher!.findMatch(buffer, _triggers);
        if (match != null) {
          _lastTriggeredAt = now;
          final String reason = match.description.trim().isNotEmpty
              ? match.description.trim()
              : '${match.name} detected';
          await _controller!.pauseMediaPlayback(reason);
          FlutterForegroundTask.sendDataToMain({
            'type': 'trigger',
            'name': match.name,
            'reason': reason,
            'timestamp': now.toIso8601String(),
          });
        }
      }
    });
  }

  @override
  void onRepeatEvent(DateTime timestamp) {
    // Listening is event-driven via MicrophoneService stream.
  }

  @override
  Future<void> onDestroy(DateTime timestamp) async {
    await _mic?.dispose();
    _classifier?.dispose();
    _matcher?.dispose();
  }
}

class BackgroundService {
  static Future<void> initializeService() async {
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'horn_guard',
        channelName: 'Horn Guard Service',
        channelDescription:
            'Continuously listens for horns and custom audio triggers',
        channelImportance: NotificationChannelImportance.LOW,
        priority: NotificationPriority.LOW,
      ),
      iosNotificationOptions: const IOSNotificationOptions(
        showNotification: true,
        playSound: false,
      ),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.nothing(),
        autoRunOnBoot: false,
        allowWakeLock: true,
        allowWifiLock: false,
      ),
    );
  }

  static Future<ServiceRequestResult> startService() async {
    if (await FlutterForegroundTask.isRunningService) {
      return FlutterForegroundTask.restartService();
    }
    return FlutterForegroundTask.startService(
      serviceId: 256,
      notificationTitle: 'Horn Guard Active',
      notificationText: 'Listening for horns & custom audio triggers...',
      callback: startCallback,
    );
  }

  static Future<ServiceRequestResult> stopService() async {
    return FlutterForegroundTask.stopService();
  }
}
