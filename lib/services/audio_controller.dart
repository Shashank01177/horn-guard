import 'package:audio_session/audio_session.dart';
import 'package:flutter/services.dart';
import 'package:volume_controller/volume_controller.dart';

class AudioController {
  static const MethodChannel _channel = MethodChannel('com.hornguard/audio');

  final VolumeController _volumeController;
  bool _isAudioPaused = false;

  AudioController({VolumeController? volumeController})
      : _volumeController = volumeController ?? VolumeController();

  bool get isAudioPaused => _isAudioPaused;

  Future<void> pauseMediaPlayback() async {
    try {
      await _channel.invokeMethod<void>('pauseMedia');
      _isAudioPaused = true;
      return;
    } on PlatformException {
      await _pauseWithAudioSessionFallback();
    } on MissingPluginException {
      await _pauseWithAudioSessionFallback();
    }
  }

  Future<void> resumeMedia() async {
    try {
      await _channel.invokeMethod<void>('resumeMedia');
      _isAudioPaused = false;
      return;
    } on PlatformException {
      await _resumeWithAudioSessionFallback();
    } on MissingPluginException {
      await _resumeWithAudioSessionFallback();
    }
  }

  Future<void> setVolume(double level) async {
    final double clampedLevel = level.clamp(0.0, 1.0).toDouble();
    try {
      await _channel.invokeMethod<void>(
        'setVolume',
        <String, dynamic>{'level': clampedLevel},
      );
    } on PlatformException {
      _volumeController.setVolume(clampedLevel, showSystemUI: false);
    } on MissingPluginException {
      _volumeController.setVolume(clampedLevel, showSystemUI: false);
    }
  }

  Future<double> getVolume() async {
    return _volumeController.getVolume();
  }

  Future<void> _pauseWithAudioSessionFallback() async {
    try {
      final AudioSession session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.speech());
      final bool activated = await session.setActive(true);
      if (activated) {
        _isAudioPaused = true;
      }
    } catch (_) {
      // Ignore fallback failures in restricted background contexts.
    }
  }

  Future<void> _resumeWithAudioSessionFallback() async {
    try {
      final AudioSession session = await AudioSession.instance;
      await session.setActive(false);
      _isAudioPaused = false;
    } catch (_) {
      // Ignore fallback failures in restricted background contexts.
    }
  }
}