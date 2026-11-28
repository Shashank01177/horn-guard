import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:horn_stopper/services/audio_classifier.dart';
import 'package:horn_stopper/services/audio_controller.dart';
import 'package:horn_stopper/services/microphone_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

@pragma('vm:entry-point')
void startCallback() {
  FlutterForegroundTask.setTaskHandler(HornTaskHandler());
}

class HornTaskHandler extends TaskHandler {
  MicrophoneService? _microphoneService;
  AudioClassifier? _audioClassifier;
  AudioController? _audioController;

  double _sensitivity = 0.6;
  bool _pauseAudio = true;
  bool _controlVolume = false;
  double _targetVolume = 0.0;

  bool _isProcessing = false;
  bool _isAudioPaused = false;
  DateTime? _lastDetected;

  static const Duration _notificationResetDelay = Duration(seconds: 5);

  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
    _microphoneService = MicrophoneService();
    _audioClassifier = AudioClassifier();
    _audioController = AudioController();

    await _loadSettings();
    await Future.value(_audioClassifier!.loadModel());
    await Future.value(_microphoneService!.startListening(_onAudioBuffer));

    FlutterForegroundTask.sendDataToMain(<String, dynamic>{
      'isListening': _microphoneService?.isListening ?? false,
      'sensitivity': _sensitivity,
    });
  }

  @override
  Future<void> onRepeatEvent(DateTime timestamp) async {
    await _loadSettings();

    final bool isListening = _microphoneService?.isListening ?? false;
    if (!isListening && _microphoneService != null) {
      await Future.value(_microphoneService!.startListening(_onAudioBuffer));
    }

    if (_lastDetected != null &&
        timestamp.difference(_lastDetected!) > _notificationResetDelay) {
      await FlutterForegroundTask.updateService(
        notificationTitle: 'Horn Guard Active',
        notificationText: 'Listening for vehicle horns...',
      );
    }

    FlutterForegroundTask.sendDataToMain(<String, dynamic>{
      'isListening': _microphoneService?.isListening ?? false,
      'lastDetected': _lastDetected?.toIso8601String(),
      'isAudioPaused': _isAudioPaused,
      'sensitivity': _sensitivity,
    });
  }

  @override
  void onReceiveData(Object data) {
    if (data is Map) {
      if (data.containsKey('hornSensitivity')) {
        final dynamic value = data['hornSensitivity'];
        if (value is num) {
          _sensitivity = value.toDouble().clamp(0.0, 1.0);
        }
      }
      if (data.containsKey('pauseAudio') && data['pauseAudio'] is bool) {
        _pauseAudio = data['pauseAudio'] as bool;
      }
      if (data.containsKey('controlVolume') && data['controlVolume'] is bool) {
        _controlVolume = data['controlVolume'] as bool;
      }
      if (data.containsKey('targetVolume')) {
        final dynamic value = data['targetVolume'];
        if (value is num) {
          _targetVolume = value.toDouble().clamp(0.0, 1.0);
        }
      }
      if (data['action'] == 'reloadSettings') {
        unawaited(_loadSettings());
      }
    }
  }

  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {
    await Future.value(_microphoneService?.stopListening());
    _microphoneService?.dispose();
    _audioClassifier?.dispose();

    _microphoneService = null;
    _audioClassifier = null;
    _audioController = null;

    FlutterForegroundTask.sendDataToMain(<String, dynamic>{
      'isListening': false,
    });
  }

  Future<void> _onAudioBuffer(Float32List samples) async {
    if (_isProcessing || _audioClassifier == null) {
      return;
    }

    _isProcessing = true;
    try {
      final double confidence =
          await Future.value(_audioClassifier!.classifyAudio(samples));

      if (confidence >= _sensitivity) {
        _lastDetected = DateTime.now();

        if (_pauseAudio && _audioController != null) {
          await Future.value(_audioController!.pauseMediaPlayback());
          _isAudioPaused = true;
        }

        if (_controlVolume && _audioController != null) {
          await Future.value(_audioController!.setVolume(_targetVolume));
        }

        await FlutterForegroundTask.updateService(
          notificationTitle: 'Horn Detected!',
          notificationText:
              'Confidence: ${(confidence * 100).toStringAsFixed(0)}%',
        );

        FlutterForegroundTask.sendDataToMain(<String, dynamic>{
          'hornDetected': true,
          'confidence': confidence,
          'lastDetected': _lastDetected!.toIso8601String(),
          'isAudioPaused': _isAudioPaused,
        });
      }
    } finally {
      _isProcessing = false;
    }
  }

  Future<void> _loadSettings() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.reload();

    final String? configJson =
        prefs.getString('app_config') ?? prefs.getString('appConfig');
    if (configJson != null && configJson.isNotEmpty) {
      try {
        final dynamic decoded = jsonDecode(configJson);
        if (decoded is Map<String, dynamic>) {
          final dynamic sensitivity = decoded['hornSensitivity'];
          if (sensitivity is num) {
            _sensitivity = sensitivity.toDouble().clamp(0.0, 1.0);
          }
          if (decoded['pauseAudio'] is bool) {
            _pauseAudio = decoded['pauseAudio'] as bool;
          }
          if (decoded['controlVolume'] is bool) {
            _controlVolume = decoded['controlVolume'] as bool;
          }
          final dynamic targetVolume = decoded['targetVolume'];
          if (targetVolume is num) {
            _targetVolume = targetVolume.toDouble().clamp(0.0, 1.0);
          }
          return;
        }
      } catch (_) {
        // Fall through to individual SharedPreferences keys.
      }
    }

    _sensitivity = (prefs.getDouble('hornSensitivity') ??
            prefs.getDouble('horn_sensitivity') ??
            0.6)
        .clamp(0.0, 1.0);
    _pauseAudio = prefs.getBool('pauseAudio') ??
        prefs.getBool('pause_audio') ??
        true;
    _controlVolume = prefs.getBool('controlVolume') ??
        prefs.getBool('control_volume') ??
        false;
    _targetVolume = (prefs.getDouble('targetVolume') ??
            prefs.getDouble('target_volume') ??
            0.0)
        .clamp(0.0, 1.0);
  }
}

class BackgroundService {
  static const int _serviceId = 256;

  static Future<void> initializeService() async {
    FlutterForegroundTask.initCommunicationPort();
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'horn_stopper_service',
        channelName: 'Horn Guard Listening Service',
        channelDescription:
            'Keeps the microphone listening for vehicle horns in the background.',
        channelImportance: NotificationChannelImportance.LOW,
        priority: NotificationPriority.LOW,
        onlyAlertOnce: true,
      ),
      iosNotificationOptions: const IOSNotificationOptions(
        showNotification: true,
        playSound: false,
      ),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.repeat(5000),
        autoRunOnBoot: false,
        autoRunOnMyPackageReplaced: true,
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
      serviceId: _serviceId,
      notificationTitle: 'Horn Guard Active',
      notificationText: 'Listening for vehicle horns...',
      callback: startCallback,
    );
  }

  static Future<ServiceRequestResult> stopService() async {
    return FlutterForegroundTask.stopService();
  }
}
