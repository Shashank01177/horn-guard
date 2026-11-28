import 'dart:convert';

class AudioTrigger {
  final String id;
  final String name;
  final String description;
  final String audioFilePath;
  final DateTime createdAt;
  final bool isEnabled;
  final double sensitivity;

  const AudioTrigger({
    required this.id,
    required this.name,
    required this.description,
    required this.audioFilePath,
    required this.createdAt,
    this.isEnabled = true,
    this.sensitivity = 0.7,
  });

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'description': description,
      'audioFilePath': audioFilePath,
      'createdAt': createdAt.toIso8601String(),
      'isEnabled': isEnabled,
      'sensitivity': sensitivity,
    };
  }

  factory AudioTrigger.fromJson(Map<String, dynamic> json) {
    final rawCreatedAt = json['createdAt'];
    final DateTime parsedCreatedAt;
    if (rawCreatedAt is int) {
      parsedCreatedAt = DateTime.fromMillisecondsSinceEpoch(rawCreatedAt);
    } else {
      parsedCreatedAt = DateTime.parse(rawCreatedAt as String);
    }

    return AudioTrigger(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String? ?? '',
      audioFilePath: json['audioFilePath'] as String,
      createdAt: parsedCreatedAt,
      isEnabled: json['isEnabled'] as bool? ?? true,
      sensitivity: (json['sensitivity'] as num?)?.toDouble() ?? 0.7,
    );
  }

  String toJsonString() => jsonEncode(toJson());

  factory AudioTrigger.fromJsonString(String source) {
    return AudioTrigger.fromJson(jsonDecode(source) as Map<String, dynamic>);
  }

  AudioTrigger copyWith({
    String? id,
    String? name,
    String? description,
    String? audioFilePath,
    DateTime? createdAt,
    bool? isEnabled,
    double? sensitivity,
  }) {
    return AudioTrigger(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      audioFilePath: audioFilePath ?? this.audioFilePath,
      createdAt: createdAt ?? this.createdAt,
      isEnabled: isEnabled ?? this.isEnabled,
      sensitivity: sensitivity ?? this.sensitivity,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AudioTrigger &&
        other.id == id &&
        other.name == name &&
        other.description == description &&
        other.audioFilePath == audioFilePath &&
        other.createdAt == createdAt &&
        other.isEnabled == isEnabled &&
        other.sensitivity == sensitivity;
  }

  @override
  int get hashCode {
    return Object.hash(
      id,
      name,
      description,
      audioFilePath,
      createdAt,
      isEnabled,
      sensitivity,
    );
  }

  @override
  String toString() {
    return 'AudioTrigger(id: $id, name: $name, description: $description, '
        'audioFilePath: $audioFilePath, createdAt: $createdAt, '
        'isEnabled: $isEnabled, sensitivity: $sensitivity)';
  }
}