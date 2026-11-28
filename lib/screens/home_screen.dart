import 'dart:isolate';

import 'package:flutter/material.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:provider/provider.dart';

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
  bool _isListening = false;
  String? _lastTriggerName;
  DateTime? _lastTriggerTime;
  bool _isMediaPaused = false;
  ReceivePort? _receivePort;

  @override
  void initState() {
    super.initState();
    _registerReceivePort();
  }

  void _registerReceivePort() {
    _receivePort = FlutterForegroundTask.receivePort;
    _receivePort?.listen((data) {
      if (data is Map && mounted) {
        setState(() {
          _lastTriggerName = data['name']?.toString() ?? 'Horn';
          _lastTriggerTime = DateTime.now();
          _isMediaPaused = true;
        });
      }
    });
  }

  @override
  void dispose() {
    _receivePort?.close();
    super.dispose();
  }

  Future<void> _toggleListening() async {
    if (_isListening) {
      await BackgroundService.stopService();
    } else {
      await BackgroundService.startService();
    }
    if (!mounted) return;
    setState(() {
      _isListening = !_isListening;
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
              onPressed: () => Navigator.pushNamed(context, '/triggers'),
            ),
            IconButton(
              icon: const Icon(Icons.settings),
              onPressed: () => Navigator.pushNamed(context, '/settings'),
            ),
          ],
        ),
        body: Center(
          child: Padding(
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
                  lastDetectedName: _lastTriggerName,
                  lastDetectedTime: _lastTriggerTime,
                  isMediaPaused: _isMediaPaused,
                ),
                const SizedBox(height: 16),
                Consumer<CustomTriggerService>(
                  builder: (context, triggerService, child) {
                    final enabledTriggers = triggerService.triggers
                        .where((trigger) => trigger.isEnabled)
                        .toList();
                    if (enabledTriggers.isEmpty) {
                      return const SizedBox.shrink();
                    }
                    return Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      alignment: WrapAlignment.center,
                      children: enabledTriggers
                          .map(
                            (trigger) => Chip(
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
        floatingActionButton: FloatingActionButton(
          onPressed: _toggleListening,
          child: Icon(_isListening ? Icons.stop : Icons.play_arrow),
        ),
      ),
    );
  }
}
