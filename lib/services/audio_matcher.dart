import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import '../models/audio_trigger.dart';

class AudioMatcher {
  final Map<String, Float32List> _triggerBuffers;

  AudioMatcher._(this._triggerBuffers);

  static Future<AudioMatcher> create(List<AudioTrigger> triggers) async {
    final Map<String, Float32List> buffers = <String, Float32List>{};

    for (final AudioTrigger trigger in triggers) {
      if (!trigger.isEnabled) {
        continue;
      }

      final File file = File(trigger.filePath);
      if (!await file.exists()) {
        continue;
      }

      final Uint8List bytes = await file.readAsBytes();
      final int sampleCount = bytes.length ~/ 2;
      if (sampleCount == 0) {
        continue;
      }

      final ByteData byteData = ByteData.sublistView(bytes);
      final Float32List samples = Float32List(sampleCount);
      for (int i = 0; i < sampleCount; i++) {
        samples[i] = byteData.getInt16(i * 2, Endian.little) / 32768.0;
      }

      buffers[trigger.id] = samples;
    }

    return AudioMatcher._(buffers);
  }

  Future<AudioTrigger?> findMatch(
    Float32List incomingBuffer,
    List<AudioTrigger> triggers,
  ) async {
    for (final AudioTrigger trigger in triggers) {
      if (!trigger.isEnabled) {
        continue;
      }

      final Float32List? triggerBuffer = _triggerBuffers[trigger.id];
      if (triggerBuffer == null || triggerBuffer.isEmpty) {
        continue;
      }

      final int n = triggerBuffer.length;
      if (incomingBuffer.length < n) {
        continue;
      }

      final Float32List recentSamples = Float32List.sublistView(
        incomingBuffer,
        incomingBuffer.length - n,
      );
      final double score = _crossCorrelation(recentSamples, triggerBuffer);
      if (score > trigger.sensitivity) {
        return trigger;
      }
    }

    return null;
  }

  double _crossCorrelation(Float32List a, Float32List b) {
    if (a.length != b.length || a.isEmpty) {
      return 0.0;
    }

    double dotProduct = 0.0;
    double normASquared = 0.0;
    double normBSquared = 0.0;

    for (int i = 0; i < a.length; i++) {
      final double av = a[i];
      final double bv = b[i];
      dotProduct += av * bv;
      normASquared += av * av;
      normBSquared += bv * bv;
    }

    final double normA = sqrt(normASquared);
    final double normB = sqrt(normBSquared);
    if (normA == 0.0 || normB == 0.0) {
      return 0.0;
    }

    return dotProduct / (normA * normB);
  }

  void dispose() {
    _triggerBuffers.clear();
  }
}
