import 'dart:async';
import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/audio_trigger.dart';
import 'audio_classifier.dart';
import 'audio_controller.dart';
import 'audio_matcher.dart';
import 'microphone_service.dart';

@pragma('vm:entry-point')
void startCallback() {
  FlutterForegroundTask.setTaskHandler(HornGuardTaskHandler());
}

class HornGuardTaskHandler implements FlutterForegroundTaskHandler {
  MicrophoneService? _mic;
  AudioClassifier? _classifier;
  AudioController? _controller;
  AudioMatcher? _matcher;
  List<AudioTrigger> _triggers = [];
  double _hornSensitivity = 0.6;

  @override
  Future<void> onStart(DateTime startTime, SendPort? sendPort) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    _hornSensitivity =
        prefs.getDouble('horn_sensitivity') ??
        prefs.getDouble('hornSensitivity') ??
        0.6;

    final String? triggersJson =
        prefs.getString('triggers') ?? prefs.getString('audio_triggers');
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
    await _classifier!.loadModel();
    _controller = AudioController();
    _matcher = await AudioMatcher.create(_triggers);
    _mic = MicrophoneService();

    await _mic!.startListening((Float32List buffer) async {
      // Horn detection
      final double hornConf = await _classifier!.classifyAudio(buffer);
      if (hornConf > _hornSensitivity) {
        await _controller!.pauseMediaPlayback('Horn detected nearby');
        sendPort?.send({
          'type': 'horn',
          'timestamp': DateTime.now().toIso8601String(),
        });
        return;
      }

      // Custom trigger detection
      final AudioTrigger? match = await _matcher!.findMatch(buffer, _triggers);
      if (match != null) {
        await _controller!.pauseMediaPlayback('${match.name} detected');
        sendPort?.send({
          'type': 'trigger',
          'name': match.name,
          'timestamp': DateTime.now().toIso8601String(),
        });
      }
    });
  }

  @override
  Future<void> onRepeatEvent(DateTime timestamp, SendPort? sendPort) async {
    // Listening is event-driven.
  }

  @override
  Future<void> onDestroy(DateTime timestamp, SendPort? sendPort) async {
    await _mic?.stopListening();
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
        notificationText: 'Initializing...',
      ),
      iosNotificationOptions: const IOSNotificationOptions(),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.nothing(),
      ),
    );
  }

  static Future<void> startService() async {
    await FlutterForegroundTask.startService(
      notificationTitle: 'Horn Guard Active',
      notificationText: 'Listening for sounds...',
      callback: startCallback,
    );
  }

  static Future<void> stopService() async {
    await FlutterForegroundTask.stopService();
  }
}