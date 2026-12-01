import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_sound/flutter_sound.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../models/audio_trigger.dart';

class CustomTriggerService extends ChangeNotifier {
  static const String _triggersKey = 'custom_triggers';

  List<AudioTrigger> _triggers = [];
  final FlutterSoundRecorder _recorder = FlutterSoundRecorder();
  bool _isRecording = false;
  String? _currentRecordingPath;
  AudioTrigger? _pendingTrigger;
  bool _isRecorderInitialized = false;

  bool get isRecording => _isRecording;
  List<AudioTrigger> get triggers => List<AudioTrigger>.unmodifiable(_triggers);

  Future<void> loadTriggers() async {
    final prefs = await SharedPreferences.getInstance();
    final rawJson = prefs.getString(_triggersKey);

    if (rawJson == null || rawJson.isEmpty) {
      _triggers = [];
      notifyListeners();
      return;
    }

    try {
      final decoded = jsonDecode(rawJson) as List<dynamic>;
      _triggers = decoded
          .map((item) => AudioTrigger.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      _triggers = [];
    }

    notifyListeners();
  }

  Future<void> saveTriggers() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_triggers.map((t) => t.toJson()).toList());
    await prefs.setString(_triggersKey, encoded);
  }

  Future<void> startRecording(String name, String description) async {
    if (_isRecording) {
      return;
    }

    final permissionStatus = await Permission.microphone.request();
    if (!permissionStatus.isGranted) {
      throw RecordingPermissionException('Microphone permission not granted');
    }

    if (!_isRecorderInitialized) {
      await _recorder.openRecorder();
      _isRecorderInitialized = true;
    }

    final tempDir = await getTemporaryDirectory();
    final tempId = const Uuid().v4();
    final recordingPath = '${tempDir.path}/$tempId.aac';

    _currentRecordingPath = recordingPath.replaceAll('.aac', '.wav');
    _pendingTrigger = AudioTrigger(
      id: tempId,
      name: name,
      description: description,
      audioFilePath: _currentRecordingPath!,
      isEnabled: true,
      createdAt: DateTime.now(),
    );

    await _recorder.startRecorder(
      toFile: _currentRecordingPath,
      codec: Codec.pcm16WAV,
      sampleRate: 16000,
      numChannels: 1,
    );

    _isRecording = true;
    notifyListeners();
  }

  Future<AudioTrigger?> stopRecording() async {
    if (!_isRecording) {
      return null;
    }

    await _recorder.stopRecorder();
    _isRecording = false;

    final recordingPath = _currentRecordingPath;
    final pending = _pendingTrigger;
    _currentRecordingPath = null;
    _pendingTrigger = null;

    if (recordingPath == null || pending == null) {
      notifyListeners();
      return null;
    }

    final documentsDir = await getApplicationDocumentsDirectory();
    final id = const Uuid().v4();
    final destinationPath = '${documentsDir.path}/$id.wav';

    final tempFile = File(recordingPath);
    if (await tempFile.exists()) {
      try {
        await tempFile.rename(destinationPath);
      } on FileSystemException {
        await tempFile.copy(destinationPath);
        await tempFile.delete();
      }
    }

    final trigger = AudioTrigger(
      id: id,
      name: pending.name,
      description: pending.description,
      audioFilePath: destinationPath,
      isEnabled: true,
      createdAt: DateTime.now(),
    );

    _triggers.add(trigger);
    await saveTriggers();
    notifyListeners();
    return trigger;
  }

  Future<void> deleteTrigger(String id) async {
    final index = _triggers.indexWhere((t) => t.id == id);
    if (index == -1) {
      return;
    }

    final trigger = _triggers[index];
    final file = File(trigger.audioFilePath);
    if (await file.exists()) {
      await file.delete();
    }

    _triggers.removeAt(index);
    await saveTriggers();
    notifyListeners();
  }

  Future<void> toggleTrigger(String id, bool enabled) async {
    final index = _triggers.indexWhere((t) => t.id == id);
    if (index == -1) {
      return;
    }

    _triggers[index] = _triggers[index].copyWith(isEnabled: enabled);
    await saveTriggers();
    notifyListeners();
  }

  Future<void> updateTrigger(AudioTrigger updated) async {
    final index = _triggers.indexWhere((t) => t.id == updated.id);
    if (index == -1) {
      return;
    }

    _triggers[index] = updated;
    await saveTriggers();
    notifyListeners();
  }

  @override
  void dispose() {
    if (_isRecorderInitialized) {
      _recorder.closeRecorder();
      _isRecorderInitialized = false;
    }
    super.dispose();
  }
}