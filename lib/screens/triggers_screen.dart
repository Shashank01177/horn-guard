import 'dart:async';

import 'package:flutter/material.dart';
import 'package:horn_stopper/models/audio_trigger.dart';
import 'package:horn_stopper/services/custom_trigger_service.dart';
import 'package:horn_stopper/widgets/trigger_card.dart';
import 'package:provider/provider.dart';

class TriggersScreen extends StatefulWidget {
  const TriggersScreen({super.key});

  @override
  State<TriggersScreen> createState() => _TriggersScreenState();
}

class _TriggersScreenState extends State<TriggersScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  bool _isRecording = false;
  Timer? _timer;
  int _recordSeconds = 0;

  @override
  void dispose() {
    _timer?.cancel();
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  String _formatDuration(int seconds) {
    final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return '$minutes:$secs';
  }

  Future<void> _startRecording(
    CustomTriggerService service,
    StateSetter setSheetState,
  ) async {
    final name = _nameController.text.trim().isEmpty
        ? 'Custom Audio ${service.triggers.length + 1}'
        : _nameController.text.trim();
    final reason = _descController.text.trim().isEmpty
        ? '$name detected'
        : _descController.text.trim();

    _timer?.cancel();
    setState(() {
      _isRecording = true;
      _recordSeconds = 0;
    });
    setSheetState(() {});

    try {
      await service.startRecording(name, reason);
    } catch (e) {
      if (mounted) {
        setState(() => _isRecording = false);
        setSheetState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not start recording: $e')),
        );
      }
      return;
    }

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) {
        _timer?.cancel();
        return;
      }
      setState(() {
        _recordSeconds++;
      });
      setSheetState(() {});
    });
  }

  Future<void> _stopRecording(
    CustomTriggerService service,
    BuildContext sheetContext,
    StateSetter setSheetState,
  ) async {
    _timer?.cancel();
    _timer = null;

    setState(() {
      _isRecording = false;
      _recordSeconds = 0;
    });
    setSheetState(() {});

    await service.stopRecording();

    _nameController.clear();
    _descController.clear();

    if (sheetContext.mounted) {
      Navigator.of(sheetContext).pop();
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Trigger saved!')),
    );
  }

  void _showAddTriggerDialog() {
    final service = context.read<CustomTriggerService>();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Add Custom Trigger',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _nameController,
                    enabled: !_isRecording,
                    decoration: const InputDecoration(
                      labelText: 'Audio Name',
                      hintText: 'e.g., Mom calling my name',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _descController,
                    enabled: !_isRecording,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Reason / Notification Message',
                      hintText: 'e.g., Mom is calling you!',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 20),
                  if (_isRecording)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 400),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: _recordSeconds.isEven
                            ? Colors.red.withOpacity(0.25)
                            : Colors.red.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: _recordSeconds.isEven
                              ? Colors.redAccent
                              : Colors.red,
                          width: _recordSeconds.isEven ? 2.5 : 1.5,
                        ),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.fiber_manual_record,
                                color: Colors.red,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Recording ${_formatDuration(_recordSeconds)}',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(
                                      color: Colors.redAccent,
                                      fontWeight: FontWeight.bold,
                                    ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton.icon(
                            onPressed: () => _stopRecording(
                              service,
                              sheetContext,
                              setSheetState,
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red,
                              foregroundColor: Colors.white,
                              minimumSize: const Size.fromHeight(48),
                            ),
                            icon: const Icon(Icons.stop),
                            label: const Text('Stop'),
                          ),
                        ],
                      ),
                    )
                  else
                    ElevatedButton.icon(
                      onPressed: () => _startRecording(service, setSheetState),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(56),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: const Icon(Icons.mic, size: 28),
                      label: const Text(
                        'Record Trigger',
                        style: TextStyle(fontSize: 16),
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      if (_isRecording) {
        _timer?.cancel();
        _timer = null;
        if (mounted) {
          setState(() {
            _isRecording = false;
            _recordSeconds = 0;
          });
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Custom Triggers'),
      ),
      body: Consumer<CustomTriggerService>(
        builder: (context, service, _) {
          final List<AudioTrigger> triggers = service.triggers;
          if (triggers.isEmpty) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.mic_off,
                    size: 64,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 16),
                  Text('No custom triggers yet'),
                ],
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: triggers.length,
            itemBuilder: (context, index) {
              return TriggerCard(
                trigger: triggers[index],
                service: service,
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddTriggerDialog,
        child: const Icon(Icons.add),
      ),
    );
  }
}
