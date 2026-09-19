# Flutter Edge Vision Classifier

A real-time on-device vision classifier for Flutter that lets you teach, classify, and update custom visual classes on the fly using Google's MediaPipe MobileNetV3 image embedder and few-shot cosine similarity.

[![Flutter](https://img.shields.io/badge/Flutter-3.27+-02569B?logo=flutter)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.13+-0175C2?logo=dart)](https://dart.dev)
[![Platform](https://img.shields.io/badge/Platforms-macOS%20|%20Android%20|%20iOS-4E73DF)](#platform-support)
[![License](https://img.shields.io/badge/License-Apache%202.0-blue.svg)](LICENSE)

> **Disclaimer:** This is an independent project and is not an official Google product or project.

---

## Installation

Clone the repository and fetch the dependencies:

```bash
git clone https://github.com/ghchinoy/flutter-edge.git
cd flutter-edge
flutter pub get
```

The pre-trained Google MediaPipe MobileNetV3 small embedder model (`assets/models/mobilenet_v3_small.tflite`) is already bundled in the repository.

---

## Quick Start

Launch the application on your target device or desktop:

```bash
# macOS Desktop (uses FaceTime HD or external USB webcam)
flutter run -d macos

# Android (device or emulator)
flutter run -d android

# iOS (physical device or simulator)
flutter run -d ios
```

### In-App Experience

1. **Aim the Camera**: Frame an object inside the 224x224 targeting reticle in the live viewfinder.
2. **Train a Class**: Press and hold the **Hold to Train** button for a class (e.g., *Target Object A*) for 1–2 seconds while rotating the object slightly to capture 10–20 embedding vectors.
3. **Train Background**: Point the camera away from the object and train the *Background / Empty* class.
4. **Live Prediction**: Watch the **Decision Status Bar** highlight the winning object in real time with low latency (<30ms) and see the progress bars reflect live probabilities.
5. **Add New Classes**: Tap **+ Add Class** anytime to define new objects with custom names and accent colors.

---

## Architecture Overview

Instead of relying on a static, pre-defined classification head that cannot learn new categories without cloud re-training, this app uses an on-device **Teachable Machine** architecture:

```
┌────────────────────────────────────────────────────────┐
│                      FLUTTER UI                        │
│ ┌────────────────────────────────────────────────────┐ │
│ │ 🎯 DECISION STATUS BAR: Winning Class • 18ms • FPS │ │
│ ├────────────────────────────────────────────────────┤ │
│ │ CAMERA VIEWFINDER: Live feed + 224x224 Reticle     │ │
│ ├────────────────────────────────────────────────────┤ │
│ │ MONITORED CLASSES & LIVE PROBABILITY BARS          │ │
│ │ [● Object A    █████████░ 88%] [Hold to Train] (14)│ │
│ │ [● Object B    █░░░░░░░░░ 12%] [Hold to Train] (9) │ │
│ │ [● Background  ░░░░░░░░░░  0%] [Hold to Train] (5) │ │
│ │ [+ Add Class] [Clear / Reset Menu] [☀️ / 🌙 Theme] │ │
│ └────────────────────────────────────────────────────┘ │
└───────────────────────────┬────────────────────────────┘
                            │ CameraImage Frame
                            ▼
┌────────────────────────────────────────────────────────┐
│            BACKGROUND TFLITE ISOLATE (NON-BLOCKING)    │
│  1. Preprocessing: YUV420/BGRA8888 center-cropped to   │
│     224x224 RGB Float32 in range [0.0, 1.0]            │
│  2. MediaPipe Embedder: mobilenet_v3_small.tflite      │
│  3. Output: 1024-D L2-normalized feature vector E      │
└───────────────────────────┬────────────────────────────┘
                            │ 1024-D Feature Vector
                            ▼
┌────────────────────────────────────────────────────────┐
│             TEACHABLE CLASSIFIER ENGINE                │
│  • Centroid Vector:  μ_c = Σ v_i / ||Σ v_i||           │
│  • Cosine Distance:  s_c = E · μ_c                     │
│  • Softmax Scaling:  P_i = exp(s_i/τ) / Σ exp(s_j/τ)   │
└────────────────────────────────────────────────────────┘
```

- **Feature Embedder**: Google MediaPipe `mobilenet_v3_small.tflite` (3.9 MB) outputs 1024-dimensional feature vectors.
- **Background Concurrency**: Inference runs inside a separate Dart isolate via `tflite_flutter`'s `IsolateInterpreter`, keeping UI rendering and camera preview at a steady 60 FPS.
- **Zero-Allocation Image Preprocessing**: Center-crops and normalizes camera image buffers (`YUV420` on Android, `BGRA8888` on iOS and macOS) directly into 4D Float32 tensors without intermediate allocations.
- **Few-Shot Engine**: Classifies vectors using centroid cosine similarity and temperature-scaled softmax ($\tau = 0.14$).
- **macOS Live Camera**: Powered by `camera_desktop` using native macOS `AVFoundation` with sandbox entitlements.
- **Dual Theming**: High-contrast dark and light modes with instant runtime toggling.

---

## Development & Verification

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (3.27 or newer)
- [Xcode](https://developer.apple.com/xcode/) (15+ for macOS desktop and iOS)
- [Android Studio / Android SDK](https://developer.android.com/studio) (API 26+ for Android)
- CocoaPods (`brew install cocoapods` or `sudo gem install cocoapods`)

### Running Verification

Run static code analysis and the test suite:

```bash
# Static analysis (zero warnings, zero errors)
flutter analyze

# Run all unit and widget tests
flutter test
```

### Production Builds

```bash
# macOS Application
flutter build macos --release

# Android APK / App Bundle
flutter build apk --release
flutter build appbundle --release

# iOS App
flutter build ipa --release
```

---

## Documentation

Comprehensive documentation is available in the [`docs/`](docs/) directory:

- [**Developer's Guide**](docs/developers-guide.md): In-depth system architecture, mathematical formulas, tensor specifications, isolate concurrency, and platform bridging.
- [**User's Guide**](docs/users-guide.md): Step-by-step walkthrough, training best practices, UI tour, class management, and troubleshooting FAQ.

---

## Contributing

This project is not currently accepting Pull Requests. However, feedback, feature ideas, and bug reports are very welcome! If you encounter an issue or have a question, please feel free to open a [GitHub Issue](https://github.com/ghchinoy/flutter-edge/issues).

---

## License

This project is licensed under the [Apache License 2.0](LICENSE).
