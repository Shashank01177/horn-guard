import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persistent configuration model for Horn Guard detection and audio actions.
class AppConfig extends ChangeNotifier {
  static const String _prefsKey = 'horn_stopper_app_config';

  double _hornSensitivity;
  bool _pauseAudio;
  bool _controlVolume;
  double _targetVolume;
  List<String> _audioSourceIds;

  AppConfig({
    double hornSensitivity = 0.6,
    bool pauseAudio = true,
    bool controlVolume = false,
    double targetVolume = 0.0,
    List<String> audioSourceIds = const [],
  })  : _hornSensitivity = hornSensitivity.clamp(0.0, 1.0).toDouble(),
        _pauseAudio = pauseAudio,
        _controlVolume = controlVolume,
        _targetVolume = targetVolume.clamp(0.0, 1.0).toDouble(),
        _audioSourceIds = List<String>.from(audioSourceIds);

  /// Detection confidence threshold in the range [0.0, 1.0].
  double get hornSensitivity => _hornSensitivity;

  set hornSensitivity(double value) {
    final clamped = value.clamp(0.0, 1.0).toDouble();
    if (_hornSensitivity == clamped) return;
    _hornSensitivity = clamped;
    notifyListeners();
  }

  /// Whether active media playback should be paused when a horn is detected.
  bool get pauseAudio => _pauseAudio;

  set pauseAudio(bool value) {
    if (_pauseAudio == value) return;
    _pauseAudio = value;
    notifyListeners();
  }

  /// Whether phone media volume should be adjusted when a horn is detected.
  bool get controlVolume => _controlVolume;

  set controlVolume(bool value) {
    if (_controlVolume == value) return;
    _controlVolume = value;
    notifyListeners();
  }

  /// Target media volume in the range [0.0, 1.0] when [controlVolume] is true.
  double get targetVolume => _targetVolume;

  set targetVolume(double value) {
    final clamped = value.clamp(0.0, 1.0).toDouble();
    if (_targetVolume == clamped) return;
    _targetVolume = clamped;
    notifyListeners();
  }

  /// Configured audio device/source identifiers managed by the user.
  List<String> get audioSourceIds => List<String>.unmodifiable(_audioSourceIds);

  set audioSourceIds(List<String> value) {
    _audioSourceIds = List<String>.from(value);
    notifyListeners();
  }

  /// Adds an audio source ID if non-empty and not already present.
  void addAudioSourceId(String id) {
    final trimmed = id.trim();
    if (trimmed.isEmpty || _audioSourceIds.contains(trimmed)) return;
    _audioSourceIds.add(trimmed);
    notifyListeners();
  }

  /// Removes an audio source ID if present.
  void removeAudioSourceId(String id) {
    if (_audioSourceIds.remove(id)) {
      notifyListeners();
    }
  }

  /// Updates this instance in place from another [AppConfig].
  void updateFrom(AppConfig other) {
    _hornSensitivity = other._hornSensitivity;
    _pauseAudio = other._pauseAudio;
    _controlVolume = other._controlVolume;
    _targetVolume = other._targetVolume;
    _audioSourceIds = List<String>.from(other._audioSourceIds);
    notifyListeners();
  }

  /// Returns a new [AppConfig] with the specified fields overridden.
  AppConfig copyWith({
    double? hornSensitivity,
    bool? pauseAudio,
    bool? controlVolume,
    double? targetVolume,
    List<String>? audioSourceIds,
  }) {
    return AppConfig(
      hornSensitivity: hornSensitivity ?? _hornSensitivity,
      pauseAudio: pauseAudio ?? _pauseAudio,
      controlVolume: controlVolume ?? _controlVolume,
      targetVolume: targetVolume ?? _targetVolume,
      audioSourceIds: audioSourceIds ?? List<String>.from(_audioSourceIds),
    );
  }

  /// Serializes this configuration to a JSON-compatible map.
  Map<String, dynamic> toJson() {
    return {
      'hornSensitivity': _hornSensitivity,
      'pauseAudio': _pauseAudio,
      'controlVolume': _controlVolume,
      'targetVolume': _targetVolume,
      'audioSourceIds': List<String>.from(_audioSourceIds),
    };
  }

  /// Deserializes an [AppConfig] from a JSON map.
  factory AppConfig.fromJson(Map<String, dynamic> json) {
    return AppConfig(
      hornSensitivity: (json['hornSensitivity'] as num?)?.toDouble() ?? 0.6,
      pauseAudio: json['pauseAudio'] as bool? ?? true,
      controlVolume: json['controlVolume'] as bool? ?? false,
      targetVolume: (json['targetVolume'] as num?)?.toDouble() ?? 0.0,
      audioSourceIds: (json['audioSourceIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
    );
  }

  /// Loads the saved [AppConfig] from [SharedPreferences], or returns defaults.
  static Future<AppConfig> loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null || raw.isEmpty) {
      return AppConfig();
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return AppConfig.fromJson(decoded);
      }
    } catch (_) {
      // Return default configuration if persisted JSON is invalid.
    }
    return AppConfig();
  }

  /// Loads saved preferences into this [AppConfig] instance and notifies listeners.
  Future<void> load() async {
    final loaded = await loadFromPrefs();
    updateFrom(loaded);
  }

  /// Persists the current configuration to [SharedPreferences].
  Future<bool> saveToPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.setString(_prefsKey, jsonEncode(toJson()));
  }
}
