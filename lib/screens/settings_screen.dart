import 'package:flutter/material.dart';
import 'package:horn_stopper/models/app_config.dart';
import 'package:provider/provider.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late double _hornSensitivity;
  late bool _pauseAudio;
  late bool _controlVolume;
  late double _targetVolume;
  late List<String> _audioSourceIds;

  final TextEditingController _sourceIdController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final config = context.read<AppConfig>();
    _hornSensitivity = config.hornSensitivity.clamp(0.0, 1.0);
    _pauseAudio = config.pauseAudio;
    _controlVolume = config.controlVolume;
    _targetVolume = config.targetVolume.clamp(0.0, 1.0);
    _audioSourceIds = List<String>.from(config.audioSourceIds);
  }

  @override
  void dispose() {
    _sourceIdController.dispose();
    super.dispose();
  }

  void _addAudioSource() {
    final id = _sourceIdController.text.trim();
    if (id.isEmpty) return;
    if (!_audioSourceIds.contains(id)) {
      setState(() {
        _audioSourceIds.add(id);
      });
    }
    _sourceIdController.clear();
  }

  void _removeAudioSource(String id) {
    setState(() {
      _audioSourceIds.remove(id);
    });
  }

  Future<void> _saveSettings() async {
    final appConfig = context.read<AppConfig>();
    appConfig.hornSensitivity = _hornSensitivity;
    appConfig.pauseAudio = _pauseAudio;
    appConfig.controlVolume = _controlVolume;
    appConfig.targetVolume = _targetVolume;
    appConfig.audioSourceIds
      ..clear()
      ..addAll(_audioSourceIds);

    await appConfig.saveToPrefs();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Settings saved')),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          _buildSectionHeader(context, 'Detection'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Horn Sensitivity'),
                    Text('${(_hornSensitivity * 100).round()}%'),
                  ],
                ),
                Slider(
                  value: _hornSensitivity,
                  min: 0.0,
                  max: 1.0,
                  divisions: 20,
                  label: '${(_hornSensitivity * 100).round()}%',
                  onChanged: (value) {
                    setState(() {
                      _hornSensitivity = value;
                    });
                  },
                ),
              ],
            ),
          ),
          const Divider(),
          _buildSectionHeader(context, 'Audio Control'),
          SwitchListTile(
            title: const Text('Pause Audio'),
            subtitle: const Text('Pause earphone media when a horn is detected'),
            value: _pauseAudio,
            onChanged: (value) {
              setState(() {
                _pauseAudio = value;
              });
            },
          ),
          SwitchListTile(
            title: const Text('Control Volume'),
            subtitle: const Text('Adjust phone media volume when a horn is detected'),
            value: _controlVolume,
            onChanged: (value) {
              setState(() {
                _controlVolume = value;
              });
            },
          ),
          if (_controlVolume)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Target Volume'),
                      Text('${(_targetVolume * 100).round()}%'),
                    ],
                  ),
                  Slider(
                    value: _targetVolume,
                    min: 0.0,
                    max: 1.0,
                    divisions: 20,
                    label: '${(_targetVolume * 100).round()}%',
                    onChanged: (value) {
                      setState(() {
                        _targetVolume = value;
                      });
                    },
                  ),
                ],
              ),
            ),
          const Divider(),
          _buildSectionHeader(context, 'Audio Sources'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _sourceIdController,
                        decoration: const InputDecoration(
                          labelText: 'Audio Source ID',
                          hintText: 'Enter audio source ID',
                          border: OutlineInputBorder(),
                        ),
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _addAudioSource(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton.icon(
                      onPressed: _addAudioSource,
                      icon: const Icon(Icons.add),
                      label: const Text('Add'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_audioSourceIds.isEmpty)
                  Text(
                    'No audio source IDs configured.',
                    style: Theme.of(context).textTheme.bodySmall,
                  )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _audioSourceIds
                        .map(
                          (id) => Chip(
                            label: Text(id),
                            onDeleted: () => _removeAudioSource(id),
                          ),
                        )
                        .toList(),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _saveSettings,
                icon: const Icon(Icons.save),
                label: const Text('Save Settings'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}