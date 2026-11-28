import 'package:audio_session/audio_session.dart';
import 'package:flutter/services.dart';

import 'notification_service.dart';

class AudioController {
  static const _channel = MethodChannel('com.hornguard/audio');

  bool _isMediaPaused = false;

  bool get isMediaPaused => _isMediaPaused;

  Future<void> pauseMediaPlayback(String reason) async {
    try {
      await _channel.invokeMethod('pauseMedia');
    } catch (_) {
      final session = await AudioSession.instance;
      await session.setActive(false);
    }
    _isMediaPaused = true;
    await NotificationService.showPausedNotification(reason);
  }

  Future<void> resumeMediaPlayback() async {
    try {
      await _channel.invokeMethod('resumeMedia');
    } catch (_) {
      final session = await AudioSession.instance;
      await session.setActive(true);
    }
    _isMediaPaused = false;
    await NotificationService.cancelNotification(42);
  }
}