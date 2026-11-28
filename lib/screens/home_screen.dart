import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:horn_stopper/models/app_config.dart';
import 'package:horn_stopper/screens/settings_screen.dart';
import 'package:horn_stopper/services/background_service.dart';
import 'package:horn_stopper/widgets/horn_indicator.dart';
import 'package:horn_stopper/widgets/status_card.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:volume_controller/volume_controller.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isListening = false;
  bool _hornDetected = false;
  DateTime? _lastDetected;
  bool _isAudioPaused = false;
  double _currentVolume = 0.0;
  Timer? _hornResetTimer;

  @override
  void initState() {
    super.initState();
    FlutterForegroundTask.addTaskDataCallback(_onReceiveTaskData);
    _initServiceState();
    _initVolumeListener();
  }

  Future<void> _initServiceState() async {
    try {
      final isRunning = await FlutterForegroundTask.isRunningService;
      if (!mounted) return;
      setState(() {
        _isListening = isRunning;
      });
    } catch (_) {
      // Ignore service state check errors on unsupported platforms.
    }
  }

  Future<void> _initVolumeListener() async {
    try {
      final volume = await VolumeController().getVolume();
      if (!mounted) return;
      setState(() {
        _currentVolume = volume;
      });
      VolumeController().listener((volume) {
        if (!mounted) return;
        setState(() {
          _currentVolume = volume;
        });
      });
    } catch (_) {
      // Ignore volume controller errors on unsupported platforms.
    }
  }

  void _onReceiveTaskData(Object data) {
    if (!mounted || data is! Map) return;

    final hornDetected = data['hornDetected'] == true;
    final isAudioPaused = data['isAudioPaused'];
    final isListening = data['isListening'];
    final volume = data['volume'];

    setState(() {
      if (isListening is bool) {
        _isListening = isListening;
      }
      if (isAudioPaused is bool) {
        _isAudioPaused = isAudioPaused;
      }
      if (volume is num) {
        _currentVolume = volume.toDouble();
      }
      if (hornDetected) {
        _hornDetected = true;
        _lastDetected = DateTime.now();
        _hornResetTimer?.cancel();
        _hornResetTimer = Timer(const Duration(seconds: 3), () {
          if (!mounted) return;
          setState(() {
            _hornDetected = false;
          });
        });
      }
    });
  }

  Future<void> _toggleListening() async {
    if (_isListening) {
      try {
        await BackgroundService.stopService();
        _hornResetTimer?.cancel();
        if (!mounted) return;
        setState(() {
          _isListening = false;
          _hornDetected = false;
        });
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to stop listening: $e')),
        );
      }
      return;
    }

    final micStatus = await Permission.microphone.request();
    if (!micStatus.isGranted) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Microphone permission is required to detect horns.'),
        ),
      );
      return;
    }

    try {
      await BackgroundService.startService();
      if (!mounted) return;
      setState(() {
        _isListening = true;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to start listening: $e')),
      );
    }
  }

  @override
  void dispose() {
    _hornResetTimer?.cancel();
    FlutterForegroundTask.removeTaskDataCallback(_onReceiveTaskData);
    try {
      VolumeController().removeListener();
    } catch (_) {
      // Ignore cleanup errors on unsupported platforms.
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Horn Guard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Settings',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const SettingsScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: Consumer<AppConfig>(
        builder: (context, appConfig, _) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Spacer(),
                  Center(
                    child: HornIndicator(
                      isListening: _isListening,
                      hornDetected: _hornDetected,
                      size: 200.0,
                    ),
                  ),
                  const SizedBox(height: 32.0),
                  StatusCard(
                    isListening: _isListening,
                    lastDetected: _lastDetected,
                    isAudioPaused: _isAudioPaused,
                    currentVolume: _currentVolume,
                  ),
                  const SizedBox(height: 16.0),
                  Text(
                    'Sensitivity: ${(appConfig.hornSensitivity * 100).round()}% • '
                    'Auto-pause: ${appConfig.pauseAudio ? 'On' : 'Off'}',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const Spacer(),
                ],
              ),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _toggleListening,
        tooltip: _isListening ? 'Stop Listening' : 'Start Listening',
        backgroundColor: _isListening
            ? Colors.redAccent
            : Theme.of(context).colorScheme.primary,
        child: Icon(_isListening ? Icons.stop : Icons.mic),
      ),
    );
  }
}
