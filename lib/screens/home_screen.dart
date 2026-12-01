import 'package:flutter/material.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../services/audio_controller.dart';
import '../services/background_service.dart';
import '../services/custom_trigger_service.dart';
import '../widgets/horn_indicator.dart';
import '../widgets/status_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final AudioController _audioController = AudioController();
  bool _isListening = false;
  String? _lastTriggerName;
  String? _lastReason;
  DateTime? _lastTriggerTime;
  bool _isMediaPaused = false;

  @override
  void initState() {
    super.initState();
    FlutterForegroundTask.addTaskDataCallback(_onReceiveTaskData);
    _syncServiceState();
  }

  Future<void> _syncServiceState() async {
    final running = await FlutterForegroundTask.isRunningService;
    if (mounted) {
      setState(() {
        _isListening = running;
      });
    }
  }

  void _onReceiveTaskData(Object data) {
    if (data is Map && mounted) {
      final reason = data['reason']?.toString() ?? 'Sound detected';
      _audioController.pauseMediaPlayback(reason);
      setState(() {
        _lastTriggerName = data['name']?.toString() ?? 'Horn';
        _lastReason = reason;
        _lastTriggerTime = DateTime.now();
        _isMediaPaused = true;
      });
    }
  }

  @override
  void dispose() {
    FlutterForegroundTask.removeTaskDataCallback(_onReceiveTaskData);
    super.dispose();
  }

  Future<void> _toggleListening() async {
    if (_isListening) {
      await BackgroundService.stopService();
      if (!mounted) return;
      setState(() {
        _isListening = false;
      });
      return;
    }

    await Permission.microphone.request();
    await Permission.notification.request();
    await FlutterForegroundTask.requestIgnoreBatteryOptimization();

    await BackgroundService.startService();
    if (!mounted) return;
    setState(() {
      _isListening = true;
      _isMediaPaused = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return WithForegroundTask(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Horn Guard'),
          actions: [
            IconButton(
              icon: const Icon(Icons.tune),
              tooltip: 'Custom Audio Triggers',
              onPressed: () => Navigator.pushNamed(context, '/triggers'),
            ),
            IconButton(
              icon: const Icon(Icons.settings),
              tooltip: 'Settings',
              onPressed: () => Navigator.pushNamed(context, '/settings'),
            ),
          ],
        ),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                HornIndicator(
                  isListening: _isListening,
                  hornDetected: _isMediaPaused,
                  size: 200,
                ),
                const SizedBox(height: 24),
                StatusCard(
                  isListening: _isListening,
                  lastDetected: _lastTriggerTime,
                  lastDetectedName: _lastTriggerName,
                  lastReason: _lastReason,
                  isAudioPaused: _isMediaPaused,
                ),
                const SizedBox(height: 16),
                Consumer<CustomTriggerService>(
                  builder: (context, triggerService, child) {
                    final enabledTriggers = triggerService.triggers
                        .where((trigger) => trigger.isEnabled)
                        .toList();
                    if (enabledTriggers.isEmpty) {
                      return OutlinedButton.icon(
                        onPressed: () =>
                            Navigator.pushNamed(context, '/triggers'),
                        icon: const Icon(Icons.mic),
                        label: const Text('Record Custom Audio Trigger'),
                      );
                    }
                    return Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      alignment: WrapAlignment.center,
                      children: enabledTriggers
                          .map(
                            (trigger) => Chip(
                              avatar: const Icon(Icons.mic, size: 16),
                              label: Text(
                                trigger.name,
                                style: const TextStyle(fontSize: 12),
                              ),
                              visualDensity: VisualDensity.compact,
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                            ),
                          )
                          .toList(),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _toggleListening,
          icon: Icon(_isListening ? Icons.stop : Icons.play_arrow),
          label: Text(_isListening ? 'Stop Listening' : 'Start Listening'),
        ),
      ),
    );
  }
}
