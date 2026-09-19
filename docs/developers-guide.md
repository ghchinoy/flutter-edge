# Developer's Guide - Flutter Edge Vision Classifier

This document provides a comprehensive technical reference for the architecture, mathematical algorithms, tensor pipelines, background concurrency, and platform integrations powering the Flutter Edge Vision Classifier.

---

## Table of Contents

1. [Architectural Philosophy](#1-architectural-philosophy)
2. [Codebase Structure](#2-codebase-structure)
3. [MediaPipe Model & Tensor Specifications](#3-mediapipe-model--tensor-specifications)
4. [Image Preprocessing & Zero-Allocation Pipeline](#4-image-preprocessing--zero-allocation-pipeline)
5. [Inference Concurrency & Background Isolates](#5-inference-concurrency--background-isolates)
6. [Mathematical Engine & Classification Algorithms](#6-mathematical-engine--classification-algorithms)
7. [Camera Pipeline & Platform Bridging](#7-camera-pipeline--platform-bridging)
8. [Theming & UI Architecture](#8-theming--ui-architecture)
9. [Testing, Diagnostics & CI Verification](#9-testing-diagnostics--ci-verification)

---

## 1. Architectural Philosophy

Standard computer vision implementations in mobile applications typically download an image classification model trained on a fixed set of classes (e.g. 1,000 ImageNet categories). Updating or adding a new category requires modifying the model weights in Python and recompiling a new `.tflite` model.

This project uses an on-device **Teachable Machine / Few-Shot Embedding** architecture:

```
[Raw Camera Stream] 
       │
       ▼
[Image Preprocessor] ──► [MediaPipe Embedder] ──► 1024-D Vector E
                                                       │
                                                       ▼
                                         [Few-Shot Metric Engine]
                                           ├── Class Centroids (μ_c)
                                           ├── Cosine Similarities (s_c)
                                           └── Temperature Softmax (P_c)
                                                       │
                                                       ▼
                                             [Reactive 60 FPS UI]
```

1. **Feature Extractor as Foundation**: A pre-trained Google MediaPipe convolutional neural network compresses any $224 \times 224$ camera frame into a high-dimensional feature vector ($E \in \mathbb{R}^{1024}$).
2. **On-Device Few-Shot Head**: The classifier head is decoupled from model training. Classes are represented as dynamic banks of embedding vectors captured live from the camera.
3. **Instant Re-indexing**: Adding a class, recording 15 samples, or renaming a class requires zero model re-training and executes in $< 1 \text{ ms}$.

---

## 2. Codebase Structure

```
lib/
├── main.dart                                    # App entrypoint, ThemeProvider, MaterialApp
├── models/
│   └── teachable_class.dart                     # TeachableClass entity & ClassificationResult DTO
├── services/
│   ├── image_embedder_service.dart              # TFLite isolate loader, YUV/BGRA preprocessors
│   └── classifier_engine.dart                   # Centroid cosine similarity & softmax engine
├── controllers/
│   └── vision_classifier_controller.dart        # Central state, camera stream loop, FPS counter
└── ui/
    ├── screens/
    │   └── classifier_screen.dart               # Viewport layout, bottom panel, class list
    └── widgets/
        ├── camera_viewfinder.dart               # Camera preview, reticle overlay, mock viewport
        ├── decision_status_bar.dart             # Winning badge, confidence, latency, FPS pill
        ├── class_progress_tile.dart             # Animated probability bar, hold-to-train button
        └── add_class_dialog.dart                # Create/rename modal with color palette
```

---

## 3. MediaPipe Model & Tensor Specifications

The application uses Google's official MediaPipe MobileNetV3 small image embedder:

- **Model File**: `assets/models/mobilenet_v3_small.tflite`
- **Model Size**: 3.9 MB (Float32 unquantized)
- **Origin**: [Google AI Edge MediaPipe Models](https://storage.googleapis.com/mediapipe-models/image_embedder/mobilenet_v3_small/float32/latest/mobilenet_v3_small.tflite)
- **Base Architecture**: MobileNetV3 Small (multiplier 0.75 depth) trained on ImageNet.

### Tensor Signatures

| Tensor Name | Direction | Shape | Data Type | Value Range | Description |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `serving_default_inputs:0` | Input | `[1, 224, 224, 3]` | `Float32` | `[0.0, 1.0]` | Normalized RGB image buffer |
| `StatefulPartitionedCall:0` | Output | `[1, 1024]` | `Float32` | $\mathbb{R}$ | Raw 1024-D feature vector |

The raw output vector is subsequently $L_2$-normalized by `ImageEmbedderService` to ensure $\|E\|_2 = 1.0$.

---

## 4. Image Preprocessing & Zero-Allocation Pipeline

Converting high-resolution camera feeds ($1280 \times 720$ or $1920 \times 1080$) at 30 FPS into a $224 \times 224$ tensor can easily cause Garbage Collection (GC) pauses if intermediate `dart:ui.Image` or `image.Image` objects are allocated every frame.

`ImageEmbedderService` implements direct pointer arithmetic over the camera's raw byte planes, performing **center-cropping, downsampling, and color conversion in a single pass directly into a pre-allocated flat Float32 buffer**:

```dart
// Flat buffer of 1 * 224 * 224 * 3 = 150,528 floats
final flatList = List<double>.filled(1 * 224 * 224 * 3, 0.0);
```

### iOS & macOS (`BGRA8888`)
Plane 0 contains interleaved `[B, G, R, A]` bytes:

$$\text{srcX} = \text{startX} + \left(\frac{x \times \text{cropSize}}{224}\right)$$

$$\text{srcY} = \text{startY} + \left(\frac{y \times \text{cropSize}}{224}\right)$$

$$\text{flat}[i++] = \frac{\text{bytes}[\text{offset} + 2]}{255.0} \quad (\text{Red})$$

$$\text{flat}[i++] = \frac{\text{bytes}[\text{offset} + 1]}{255.0} \quad (\text{Green})$$

$$\text{flat}[i++] = \frac{\text{bytes}[\text{offset} + 0]}{255.0} \quad (\text{Blue})$$

### Android (`YUV420`)
Uses Plane 0 (Y / Luminance), Plane 1 (U / Cb), and Plane 2 (V / Cr):

$$R = \text{clamp}\Big(Y + 1.402 \times (V - 128), 0, 255\Big) / 255.0$$

$$G = \text{clamp}\Big(Y - 0.344136 \times (U - 128) - 0.714136 \times (V - 128), 0, 255\Big) / 255.0$$

$$B = \text{clamp}\Big(Y + 1.772 \times (U - 128), 0, 255\Big) / 255.0$$

The flat array is reshaped using the `tflite_flutter` extension: `flatList.reshape([1, 224, 224, 3])`.

---

## 5. Inference Concurrency & Background Isolates

To guarantee that the camera feed and UI animations remain at 60 FPS without micro-stutters:

1. **Dedicated Dart Isolate**: `tflite_flutter` provides `IsolateInterpreter`:
   ```dart
   final options = InterpreterOptions()..threads = 2;
   _interpreter = await Interpreter.fromAsset(assetPath, options: options);
   _isolateInterpreter = await IsolateInterpreter.create(address: _interpreter!.address);
   ```
2. **Non-Blocking Execution**: Calls to `_isolateInterpreter.run(input, output)` serialize memory across ports via native pointers without blocking the main event loop.
3. **Frame Dropping / Throttling**:
   ```dart
   if (_isProcessingFrame || !_embedderService.isInitialized) return;
   _isProcessingFrame = true;
   try {
     // Preprocess and extract embedding
   } finally {
     _isProcessingFrame = false;
   }
   ```
   If inference takes 25 ms, intermediate frames delivered during that window are discarded, completely eliminating queue lag and ensuring the displayed prediction matches the physical camera view.

---

## 6. Mathematical Engine & Classification Algorithms

### Step 1: Normalization
For any feature vector $v \in \mathbb{R}^{1024}$:

$$\hat{v} = \frac{v}{\sqrt{\sum_{i=1}^{1024} v_i^2}}$$

### Step 2: Class Centroid Aggregation
When the user records $K$ samples $\{v_{c,1}, v_{c,2}, \dots, v_{c,K}\}$ for class $c$:

$$\mu_c = \frac{\sum_{j=1}^K v_{c,j}}{\left\|\sum_{j=1}^K v_{c,j}\right\|_2}$$

Because each sample is unit-length, the centroid represents the directional average in the 1024-dimensional embedding sphere.

### Step 3: Cosine Similarity
For a live frame embedding $E$:

$$s_c = E \cdot \mu_c = \sum_{i=1}^{1024} E_i \times \mu_{c,i}$$

Because both $\|E\| = 1$ and $\|\mu_c\| = 1$, $s_c \in [-1.0, 1.0]$. For 5 classes, computing all similarities takes under **0.02 milliseconds**.

### Step 4: Temperature-Scaled Softmax
To convert similarities to a responsive probability distribution $[0.0, 1.0]$:

$$P(C_i) = \frac{\exp\left(\frac{s_i - s_{\max}}{\tau}\right)}{\sum_{j=1}^N \exp\left(\frac{s_j - s_{\max}}{\tau}\right)}$$

- **Numerical Stability**: Subtracting $s_{\max} = \max_k(s_k)$ prevents floating-point overflow in $\exp(\cdot)$.
- **Temperature Parameter $\tau = 0.14$**:
  - $\tau \to 0$: Argmax (winner takes all, 100% or 0%).
  - $\tau \to \infty$: Uniform distribution ($1/N$).
  - $\tau = 0.14$ produces natural, smooth separation where target objects cleanly rise to $85\% - 98\%$.

---

## 7. Camera Pipeline & Platform Bridging

| Platform | Engine | Image Format | Hardware Acceleration |
| :--- | :--- | :--- | :--- |
| **Android** | `camera_android_camerax` | `ImageFormatGroup.yuv420` | GPU / NNAPI delegate via TFLite |
| **iOS** | `camera_avfoundation` | `ImageFormatGroup.bgra8888` | Metal / CoreML delegate via TFLite |
| **macOS** | `camera_desktop` (AVFoundation) | `ImageFormatGroup.bgra8888` | Apple Silicon Metal / XNNPack |

### macOS Integration Details
- **Entitlements**: `DebugProfile.entitlements` and `Release.entitlements` grant access to:
  - `com.apple.security.device.camera`
  - `com.apple.security.device.audio-input`
- **Dynamic Library Embedding**: The Xcode project build phase embeds `libtensorflowlite_c-mac.dylib` directly into `Contents/Resources/` inside the application bundle.
- **Mock Fallback**: If run on a headless system or simulator without physical camera hardware, `VisionClassifierController` automatically starts a simulated pattern generator so all UI and classification paths can be verified.

---

## 8. Theming & UI Architecture

The UI is built with adaptive Material 3 design and supports both Light and Dark themes:

- **State Management**: Handled via `Provider` (`ChangeNotifierProvider<VisionClassifierController>`).
- **Dynamic Contrast Tokens**:
  - Dark: Slate 900 (`#0F172A`), Slate 800 (`#1E293B`), Sky Blue (`#38BDF8`).
  - Light: Slate 50 (`#F8FAFC`), Pure White (`#FFFFFF`), Sky Blue (`#0284C7`), Border Slate (`#E2E8F0`).
- **Smooth Animations**: Probability progress bars use `TweenAnimationBuilder<double>` with `Curves.easeOutCubic` over 150ms to interpolate seamlessly between inference updates.
- **Haptic Feedback**: Long-pressing the "Hold to Train" trigger triggers `HapticFeedback.mediumImpact()`.

---

## 9. Testing, Diagnostics & CI Verification

The project includes an automated test suite across unit, isolate, and widget layers:

```bash
# Run all tests
flutter test

# Run individual test suites
flutter test test/classifier_engine_test.dart   # Tests cosine math, centroids & softmax
flutter test test/embedder_test.dart            # Tests TFLite IsolateInterpreter & model shapes
flutter test test/widget_test.dart              # Tests Status Bar, Progress Tiles & Light/Dark UI
```

### Static Analysis
```bash
flutter analyze
```
All code enforces `flutter_lints: ^6.0.0` with **zero warnings, zero errors, and zero deprecations**.
