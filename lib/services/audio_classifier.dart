import 'dart:math' as math;
import 'dart:typed_data';

import 'package:tflite_flutter/tflite_flutter.dart';

/// Classifies raw 16kHz mono PCM audio buffers using the YAMNet TFLite model
/// to detect horn and vehicle sounds.
class AudioClassifier {
  static const String modelAssetPath = 'assets/models/yamnet.tflite';
  static const int expectedSampleLength = 15600;
  static const int minHornClassIndex = 300;
  static const int maxHornClassIndex = 308;

  Interpreter? _interpreter;

  bool get isLoaded => _interpreter != null;

  /// Loads the YAMNet TFLite model from Flutter assets.
  Future<void> loadModel({InterpreterOptions? options}) async {
    if (_interpreter != null) {
      return;
    }

    final InterpreterOptions interpreterOptions = options ?? InterpreterOptions();
    _interpreter = await Interpreter.fromAsset(
      modelAssetPath,
      options: interpreterOptions,
    );
  }

  /// Runs YAMNet inference on [samples] and returns the peak confidence
  /// across horn/vehicle classes (YAMNet indices 300-308).
  double classifyAudio(Float32List samples) {
    final Interpreter? interpreter = _interpreter;
    if (interpreter == null) {
      throw StateError(
        'AudioClassifier model is not loaded. Call loadModel() first.',
      );
    }

    if (samples.isEmpty) {
      return 0.0;
    }

    final Float32List preparedSamples = _prepareInputSamples(samples);
    final List<int> inputShape = interpreter.getInputTensor(0).shape;
    final Object input =
        inputShape.length > 1 ? <Float32List>[preparedSamples] : preparedSamples;

    final List<int> outputShape = interpreter.getOutputTensor(0).shape;

    if (outputShape.length >= 2) {
      final int numFrames = outputShape[0];
      final int numClasses = outputShape[1];
      final List<List<double>> output = List<List<double>>.generate(
        numFrames,
        (_) => List<double>.filled(numClasses, 0.0),
      );

      interpreter.run(input, output);

      double maxConfidence = 0.0;
      for (final List<double> frameScores in output) {
        final double frameConfidence =
            _extractHornConfidence(frameScores, numClasses);
        if (frameConfidence > maxConfidence) {
          maxConfidence = frameConfidence;
        }
      }
      return maxConfidence;
    }

    final int numClasses = outputShape.isNotEmpty ? outputShape[0] : 0;
    if (numClasses == 0) {
      return 0.0;
    }

    final List<double> output = List<double>.filled(numClasses, 0.0);
    interpreter.run(input, output);
    return _extractHornConfidence(output, numClasses);
  }

  Float32List _prepareInputSamples(Float32List samples) {
    if (samples.length == expectedSampleLength) {
      return samples;
    }

    if (samples.length > expectedSampleLength) {
      return Float32List.sublistView(
        samples,
        samples.length - expectedSampleLength,
      );
    }

    final Float32List padded = Float32List(expectedSampleLength);
    padded.setRange(0, samples.length, samples);
    return padded;
  }

  double _extractHornConfidence(List<double> scores, int numClasses) {
    if (minHornClassIndex >= numClasses) {
      return 0.0;
    }

    final int endIndex = math.min(maxHornClassIndex, numClasses - 1);
    double maxConfidence = 0.0;
    for (int i = minHornClassIndex; i <= endIndex; i++) {
      final double score = scores[i];
      if (score > maxConfidence) {
        maxConfidence = score;
      }
    }
    return maxConfidence.clamp(0.0, 1.0);
  }

  /// Releases the underlying TFLite interpreter resources.
  void dispose() {
    _interpreter?.close();
    _interpreter = null;
  }
}
