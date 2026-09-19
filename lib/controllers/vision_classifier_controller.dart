import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import '../models/teachable_class.dart';
import '../services/classifier_engine.dart';
import '../services/image_embedder_service.dart';

/// Central state controller for live stream vision classification and training.
class VisionClassifierController extends ChangeNotifier {
  final ImageEmbedderService _embedderService = ImageEmbedderService();
  final ClassifierEngine _engine = ClassifierEngine();

  CameraController? _cameraController;
  List<CameraDescription> _availableCameras = [];
  int _selectedCameraIndex = 0;

  bool _isInitializing = true;
  bool _isProcessingFrame = false;
  String? _errorMessage;
  bool _isMockMode = false;

  String? _recordingClassId;
  ClassificationResult _currentResult = ClassificationResult.empty();
  ThemeMode _themeMode = ThemeMode.dark;

  // Metrics
  int _fpsCounter = 0;
  int _currentFps = 0;
  Timer? _fpsTimer;

  // Getters
  bool get isInitializing => _isInitializing;
  bool get isProcessingFrame => _isProcessingFrame;
  bool get isMockMode => _isMockMode;
  String? get errorMessage => _errorMessage;
  CameraController? get cameraController => _cameraController;
  List<TeachableClass> get classes => _engine.classes;
  String? get recordingClassId => _recordingClassId;
  ClassificationResult get currentResult => _currentResult;
  int get currentFps => _currentFps;
  ClassifierEngine get engine => _engine;
  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;

  /// Toggles between Dark and Light mode.
  void toggleTheme() {
    _themeMode = _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
  }

  /// Explicitly sets the theme mode.
  void setThemeMode(ThemeMode mode) {
    _themeMode = mode;
    notifyListeners();
  }

  /// Initializes both the TFLite Embedder model and the Camera stream.
  Future<void> initialize() async {
    _isInitializing = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // 1. Initialize TFLite model
      await _embedderService.initialize();

      // 2. Discover cameras
      try {
        _availableCameras = await availableCameras();
      } catch (e) {
        debugPrint('Camera discovery warning: $e');
        _availableCameras = [];
      }

      if (_availableCameras.isNotEmpty) {
        await _initializeCamera(_availableCameras[_selectedCameraIndex]);
      } else {
        // Fallback to Mock Mode for testing without physical camera hardware
        _isMockMode = true;
        _startMockStream();
      }

      // Start 1-second FPS ticker
      _fpsTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        _currentFps = _fpsCounter;
        _fpsCounter = 0;
        notifyListeners();
      });

      _isInitializing = false;
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Initialization error: $e';
      _isInitializing = false;
      notifyListeners();
    }
  }

  Future<void> _initializeCamera(CameraDescription camera) async {
    await _cameraController?.dispose();

    _cameraController = CameraController(
      camera,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: defaultTargetPlatform == TargetPlatform.android
          ? ImageFormatGroup.yuv420
          : ImageFormatGroup.bgra8888,
    );

    try {
      await _cameraController!.initialize();
      await _cameraController!.startImageStream(_onCameraFrame);
      _isMockMode = false;
    } catch (e) {
      debugPrint('Failed to start camera image stream: $e');
      _isMockMode = true;
      _startMockStream();
    }
  }

  /// Switches between available cameras (e.g. front/back).
  Future<void> switchCamera() async {
    if (_availableCameras.length <= 1) return;
    _selectedCameraIndex = (_selectedCameraIndex + 1) % _availableCameras.length;
    await _initializeCamera(_availableCameras[_selectedCameraIndex]);
    notifyListeners();
  }

  /// Handles incoming real-time camera frames.
  void _onCameraFrame(CameraImage image) async {
    if (_isProcessingFrame || !_embedderService.isInitialized) return;

    _isProcessingFrame = true;
    final stopwatch = Stopwatch()..start();

    try {
      // 1. Preprocess frame
      final tensorInput = _embedderService.preprocessCameraImage(image);

      // 2. Extract 1024-D embedding in background isolate
      final embedding = await _embedderService.extractEmbedding(tensorInput);
      stopwatch.stop();

      _processExtractedEmbedding(embedding, stopwatch.elapsedMilliseconds);
    } catch (e) {
      debugPrint('Frame processing error: $e');
    } finally {
      _isProcessingFrame = false;
    }
  }

  /// Updates class sample bank or runs classification.
  void _processExtractedEmbedding(List<double> embedding, int latencyMs) {
    _fpsCounter++;

    // If user is holding "Train" for a specific class, record this sample
    if (_recordingClassId != null) {
      _engine.addSample(_recordingClassId!, embedding);
    }

    // Always run classification to keep UI progress bars reactive
    _currentResult = _engine.classify(embedding, latencyMs: latencyMs);
    notifyListeners();
  }

  // ---- Mock Camera Stream (for Simulators or systems without physical cameras) ----
  Timer? _mockTimer;
  int _mockPatternIndex = 0;

  void _startMockStream() {
    _mockTimer?.cancel();
    _mockTimer = Timer.periodic(const Duration(milliseconds: 80), (timer) async {
      if (_isProcessingFrame || !_embedderService.isInitialized) return;
      _isProcessingFrame = true;
      final stopwatch = Stopwatch()..start();

      try {
        _mockPatternIndex++;
        // Generate simulated 224x224 RGB image based on pattern
        final flatList = List<double>.generate(1 * 224 * 224 * 3, (i) {
          final channel = i % 3;

          if (_mockPatternIndex % 3 == 0) {
            // Pattern A (dominant red)
            return channel == 0 ? 0.9 : 0.1;
          } else if (_mockPatternIndex % 3 == 1) {
            // Pattern B (dominant blue)
            return channel == 2 ? 0.9 : 0.1;
          } else {
            // Pattern C (neutral green/gray)
            return channel == 1 ? 0.8 : 0.2;
          }
        });

        final input = flatList.reshape([1, 224, 224, 3]);
        final embedding = await _embedderService.extractEmbedding(input);
        stopwatch.stop();

        _processExtractedEmbedding(embedding, stopwatch.elapsedMilliseconds);
      } catch (e) {
        debugPrint('Mock stream error: $e');
      } finally {
        _isProcessingFrame = false;
      }
    });
  }

  // ---- Training Actions ----

  /// Initiates continuous sample recording for the specified class while held.
  void startRecording(String classId) {
    _recordingClassId = classId;
    notifyListeners();
  }

  /// Stops sample recording when the user releases the button.
  void stopRecording() {
    _recordingClassId = null;
    notifyListeners();
  }

  // ---- Class Management Actions ----

  void addClass(String name, Color color) {
    _engine.addClass(name, color);
    notifyListeners();
  }

  void updateClassName(String classId, String newName) {
    _engine.updateClassName(classId, newName);
    notifyListeners();
  }

  void updateClassColor(String classId, Color newColor) {
    _engine.updateClassColor(classId, newColor);
    notifyListeners();
  }

  void removeClass(String classId) {
    if (_recordingClassId == classId) {
      _recordingClassId = null;
    }
    _engine.removeClass(classId);
    notifyListeners();
  }

  void clearSamples(String classId) {
    _engine.clearSamples(classId);
    notifyListeners();
  }

  void clearAllSamples() {
    _engine.clearAllSamples();
    notifyListeners();
  }

  void resetToDefaults() {
    _engine.resetToDefaults();
    notifyListeners();
  }

  @override
  void dispose() {
    _fpsTimer?.cancel();
    _mockTimer?.cancel();
    _cameraController?.dispose();
    _embedderService.dispose();
    super.dispose();
  }
}
