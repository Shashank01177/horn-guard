import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import '../models/audio_trigger.dart';

class AudioMatcher {
  static const int _maxHistorySamples = 16000 * 5; // 5 seconds at 16kHz

  final Map<String, Float32List> _triggerBuffers;
  final List<double> _rollingHistory = <double>[];

  AudioMatcher._(this._triggerBuffers);

  static Future<AudioMatcher> create(List<AudioTrigger> triggers) async {
    final Map<String, Float32List> buffers = <String, Float32List>{};

    for (final AudioTrigger trigger in triggers) {
      if (!trigger.isEnabled) {
        continue;
      }

      final File file = File(trigger.audioFilePath);
      if (!await file.exists()) {
        continue;
      }

      final Uint8List rawBytes = await file.readAsBytes();
      // Skip 44-byte RIFF/WAV header if present.
      final int headerOffset =
          rawBytes.length > 44 &&
                  rawBytes[0] == 0x52 && // R
                  rawBytes[1] == 0x49 && // I
                  rawBytes[2] == 0x46 && // F
                  rawBytes[3] == 0x46    // F
              ? 44
              : 0;

      final int pcmByteLength = rawBytes.length - headerOffset;
      final int sampleCount = pcmByteLength ~/ 2;
      if (sampleCount == 0) {
        continue;
      }

      final ByteData byteData = ByteData.sublistView(rawBytes, headerOffset);
      final Float32List samples = Float32List(sampleCount);
      for (int i = 0; i < sampleCount; i++) {
        samples[i] = byteData.getInt16(i * 2, Endian.little) / 32768.0;
      }

      buffers[trigger.id] = _trimSilence(samples);
    }

    return AudioMatcher._(buffers);
  }

  static Float32List _trimSilence(Float32List samples) {
    const double threshold = 0.015;
    int start = 0;
    while (start < samples.length && samples[start].abs() < threshold) {
      start++;
    }
    int end = samples.length - 1;
    while (end > start && samples[end].abs() < threshold) {
      end--;
    }
    if (start >= end) {
      return samples;
    }
    final Float32List trimmed = Float32List(end - start + 1);
    trimmed.setRange(0, trimmed.length, samples, start);
    return trimmed;
  }

  Future<AudioTrigger?> findMatch(
    Float32List incomingBuffer,
    List<AudioTrigger> triggers,
  ) async {
    _rollingHistory.addAll(incomingBuffer);
    if (_rollingHistory.length > _maxHistorySamples) {
      _rollingHistory.removeRange(
        0,
        _rollingHistory.length - _maxHistorySamples,
      );
    }

    final Float32List history = Float32List.fromList(_rollingHistory);

    for (final AudioTrigger trigger in triggers) {
      if (!trigger.isEnabled) {
        continue;
      }

      final Float32List? triggerBuffer = _triggerBuffers[trigger.id];
      if (triggerBuffer == null || triggerBuffer.isEmpty) {
        continue;
      }

      final int n = triggerBuffer.length;
      if (history.length < n) {
        continue;
      }

      final Float32List recentSamples = Float32List.sublistView(
        history,
        history.length - n,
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

    return (dotProduct / (normA * normB)).abs();
  }

  void dispose() {
    _triggerBuffers.clear();
    _rollingHistory.clear();
  }
}
