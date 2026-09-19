import 'dart:math' as math;
import 'package:camera/camera.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

/// Service responsible for running the MediaPipe MobileNetV3 Embedder model
/// in a background isolate using tflite_flutter.
class ImageEmbedderService {
  static const String modelAssetPath = 'assets/models/mobilenet_v3_small.tflite';
  static const int inputSize = 224;
  static const int embeddingDim = 1024;

  Interpreter? _interpreter;
  IsolateInterpreter? _isolateInterpreter;
  bool _isInitialized = false;

  bool get isInitialized => _isInitialized;

  /// Initializes the TFLite interpreter and isolates.
  Future<void> initialize({String assetPath = modelAssetPath}) async {
    if (_isInitialized) return;

    try {
      final options = InterpreterOptions()..threads = 2;
      _interpreter = await Interpreter.fromAsset(assetPath, options: options);

      // Create IsolateInterpreter for non-blocking UI
      _isolateInterpreter = await IsolateInterpreter.create(
        address: _interpreter!.address,
      );

      _isInitialized = true;
    } catch (e) {
      _interpreter?.close();
      _interpreter = null;
      _isolateInterpreter = null;
      rethrow;
    }
  }

  /// Runs inference on preprocessed tensor input and returns a 1024-D L2-normalized embedding.
  Future<List<double>> extractEmbedding(Object preprocessedInput) async {
    if (!_isInitialized || _isolateInterpreter == null) {
      throw StateError('ImageEmbedderService is not initialized');
    }

    final output = List.filled(1 * embeddingDim, 0.0).reshape([1, embeddingDim]);
    await _isolateInterpreter!.run(preprocessedInput, output);

    final rawVector = List<double>.from(output[0]);
    return _l2Normalize(rawVector);
  }

  /// Converts a CameraImage (YUV420 or BGRA8888) directly to a normalized 4D tensor input
  /// [1, 224, 224, 3] with center cropping.
  Object preprocessCameraImage(CameraImage image) {
    final format = image.format.group;

    if (format == ImageFormatGroup.bgra8888) {
      return _preprocessBgra(image);
    } else {
      // Default to YUV420 (standard on Android)
      return _preprocessYuv420(image);
    }
  }

  /// Center crops and converts a BGRA8888 CameraImage (iOS & macOS) to [1, 224, 224, 3] Float32.
  Object _preprocessBgra(CameraImage image) {
    final plane = image.planes[0];
    final bytes = plane.bytes;
    final width = image.width;
    final height = image.height;
    final bytesPerRow = plane.bytesPerRow;

    final cropSize = math.min(width, height);
    final startX = (width - cropSize) ~/ 2;
    final startY = (height - cropSize) ~/ 2;

    final flatList = List<double>.filled(1 * inputSize * inputSize * 3, 0.0);
    int targetIdx = 0;

    for (int y = 0; y < inputSize; y++) {
      final srcY = startY + ((y * cropSize) ~/ inputSize);
      final rowOffset = srcY * bytesPerRow;

      for (int x = 0; x < inputSize; x++) {
        final srcX = startX + ((x * cropSize) ~/ inputSize);
        final pixelOffset = rowOffset + (srcX * 4);

        if (pixelOffset + 2 < bytes.length) {
          final b = bytes[pixelOffset];
          final g = bytes[pixelOffset + 1];
          final r = bytes[pixelOffset + 2];

          // Normalize [0.0, 1.0]
          flatList[targetIdx++] = r / 255.0;
          flatList[targetIdx++] = g / 255.0;
          flatList[targetIdx++] = b / 255.0;
        } else {
          flatList[targetIdx++] = 0.0;
          flatList[targetIdx++] = 0.0;
          flatList[targetIdx++] = 0.0;
        }
      }
    }

    return flatList.reshape([1, inputSize, inputSize, 3]);
  }

  /// Center crops and converts a YUV420 CameraImage (Android) to [1, 224, 224, 3] Float32.
  Object _preprocessYuv420(CameraImage image) {
    final yPlane = image.planes[0];
    final uPlane = image.planes[1];
    final vPlane = image.planes[2];

    final yBytes = yPlane.bytes;
    final uBytes = uPlane.bytes;
    final vBytes = vPlane.bytes;

    final width = image.width;
    final height = image.height;

    final yRowStride = yPlane.bytesPerRow;
    final uvRowStride = uPlane.bytesPerRow;
    final uvPixelStride = uPlane.bytesPerPixel ?? 1;

    final cropSize = math.min(width, height);
    final startX = (width - cropSize) ~/ 2;
    final startY = (height - cropSize) ~/ 2;

    final flatList = List<double>.filled(1 * inputSize * inputSize * 3, 0.0);
    int targetIdx = 0;

    for (int y = 0; y < inputSize; y++) {
      final srcY = startY + ((y * cropSize) ~/ inputSize);
      final yRowOffset = srcY * yRowStride;
      final uvRowOffset = (srcY ~/ 2) * uvRowStride;

      for (int x = 0; x < inputSize; x++) {
        final srcX = startX + ((x * cropSize) ~/ inputSize);
        final yIndex = yRowOffset + srcX;
        final uvIndex = uvRowOffset + (srcX ~/ 2) * uvPixelStride;

        if (yIndex < yBytes.length &&
            uvIndex < uBytes.length &&
            uvIndex < vBytes.length) {
          final yVal = yBytes[yIndex];
          final uVal = uBytes[uvIndex] - 128;
          final vVal = vBytes[uvIndex] - 128;

          // YUV to RGB conversion
          final r = (yVal + 1.402 * vVal).clamp(0.0, 255.0);
          final g = (yVal - 0.344136 * uVal - 0.714136 * vVal).clamp(0.0, 255.0);
          final b = (yVal + 1.772 * uVal).clamp(0.0, 255.0);

          flatList[targetIdx++] = r / 255.0;
          flatList[targetIdx++] = g / 255.0;
          flatList[targetIdx++] = b / 255.0;
        } else {
          flatList[targetIdx++] = 0.0;
          flatList[targetIdx++] = 0.0;
          flatList[targetIdx++] = 0.0;
        }
      }
    }

    return flatList.reshape([1, inputSize, inputSize, 3]);
  }

  /// L2 normalizes a vector.
  List<double> _l2Normalize(List<double> vector) {
    double sumSq = 0.0;
    for (final v in vector) {
      sumSq += v * v;
    }
    final norm = math.sqrt(sumSq);
    if (norm == 0.0) return vector;

    return vector.map((v) => v / norm).toList();
  }

  /// Closes the underlying interpreter.
  void dispose() {
    _interpreter?.close();
    _interpreter = null;
    _isolateInterpreter = null;
    _isInitialized = false;
  }
}
