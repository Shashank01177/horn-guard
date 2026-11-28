import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_sound/flutter_sound.dart';
import 'package:permission_handler/permission_handler.dart';

class MicrophoneService {
  static const int sampleRate = 16000;
  static const int numChannels = 1;
  static const int bufferSize = 15600;

  final FlutterSoundRecorder _recorder = FlutterSoundRecorder();
  StreamController<Food>? _audioStreamController;
  StreamSubscription<Food>? _audioStreamSubscription;

  final Float32List _accumulator = Float32List(bufferSize);
  int _accumulatorIndex = 0;
  int? _pendingByte;

  bool _isRecorderOpen = false;
  bool _isListening = false;

  bool get isListening => _isListening;

  Future<void> startListening(void Function(Float32List) onBuffer) async {
    if (_isListening) {
      return;
    }

    await _ensureMicrophonePermission();

    if (!_isRecorderOpen) {
      await _recorder.openRecorder();
      _isRecorderOpen = true;
    }

    _accumulatorIndex = 0;
    _pendingByte = null;

    final controller = StreamController<Food>();
    _audioStreamController = controller;
    _audioStreamSubscription = controller.stream.listen(
      (Food food) {
        if (food is FoodData && food.data != null) {
          _processAudioBytes(food.data!, onBuffer);
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        // Prevent unhandled stream errors from crashing the isolate.
      },
    );

    try {
      await _recorder.startRecorder(
        toStream: controller.sink,
        codec: Codec.pcm16,
        numChannels: numChannels,
        sampleRate: sampleRate,
      );
      _isListening = true;
    } catch (e) {
      await _cleanupStream();
      rethrow;
    }
  }

  Future<void> stopListening() async {
    _isListening = false;

    if (_isRecorderOpen && _recorder.isRecording) {
      await _recorder.stopRecorder();
    }

    await _cleanupStream();
    _accumulatorIndex = 0;
    _pendingByte = null;
  }

  Future<void> dispose() async {
    await stopListening();

    if (_isRecorderOpen) {
      await _recorder.closeRecorder();
      _isRecorderOpen = false;
    }
  }

  Future<void> _ensureMicrophonePermission() async {
    final status = await Permission.microphone.status;
    if (status.isGranted) {
      return;
    }

    final requested = await Permission.microphone.request();
    if (!requested.isGranted) {
      throw RecordingPermissionException('Microphone permission not granted');
    }
  }

  void _processAudioBytes(
    Uint8List bytes,
    void Function(Float32List) onBuffer,
  ) {
    if (bytes.isEmpty) {
      return;
    }

    var offset = 0;

    if (_pendingByte != null) {
      final sample = _pcm16ToFloat(_pendingByte!, bytes[0]);
      _pendingByte = null;
      offset = 1;
      _appendSample(sample, onBuffer);
    }

    while (offset + 1 < bytes.length) {
      final sample = _pcm16ToFloat(bytes[offset], bytes[offset + 1]);
      offset += 2;
      _appendSample(sample, onBuffer);
    }

    if (offset < bytes.length) {
      _pendingByte = bytes[offset];
    }
  }

  double _pcm16ToFloat(int lowByte, int highByte) {
    final int16Value = (lowByte | (highByte << 8)).toSigned(16);
    return int16Value / 32768.0;
  }

  void _appendSample(double sample, void Function(Float32List) onBuffer) {
    _accumulator[_accumulatorIndex++] = sample;
    if (_accumulatorIndex >= bufferSize) {
      onBuffer(Float32List.fromList(_accumulator));
      _accumulatorIndex = 0;
    }
  }

  Future<void> _cleanupStream() async {
    await _audioStreamSubscription?.cancel();
    _audioStreamSubscription = null;
    await _audioStreamController?.close();
    _audioStreamController = null;
  }
}