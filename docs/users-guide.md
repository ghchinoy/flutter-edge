# User's Guide - Flutter Edge Vision Classifier

Welcome to the **Flutter Edge Vision Classifier**! This guide walks you through using the app to classify real-world objects in real time and teach your device brand-new visual concepts in seconds—completely on-device, privately, and without cloud servers.

---

## Table of Contents

1. [Quick Overview](#1-quick-overview)
2. [Launching the App](#2-launching-the-app)
3. [Interface Tour](#3-interface-tour)
4. [How to Train Classes Live (Step-by-Step)](#4-how-to-train-classes-live-step-by-step)
5. [Managing & Customizing Classes](#5-managing--customizing-classes)
6. [Light & Dark Mode](#6-light--dark-mode)
7. [Camera Controls](#7-camera-controls)
8. [Tips for Maximum Recognition Accuracy](#8-tips-for-maximum-recognition-accuracy)
9. [Frequently Asked Questions & Troubleshooting](#9-frequently-asked-questions--troubleshooting)

---

## 1. Quick Overview

Unlike standard vision apps that only recognize categories built into their factory models, this app is a **Live Teachable Machine**:

- **Real-Time Stream**: Analyzes live camera frames at up to 30 FPS.
- **On-the-Fly Learning**: Point your camera at an object and hold down a button to teach the app what it looks like.
- **Zero Cloud Latency**: 100% of inference and training happens directly on your device's processor using Google MediaPipe embeddings.
- **Privacy First**: No images or camera frames ever leave your device.

---

## 2. Launching the App

### macOS Desktop
Run the desktop app directly. If prompted, click **Allow** to grant access to your camera and microphone:
```bash
flutter run -d macos
```

### Android & iOS
Run on a connected mobile device:
```bash
flutter run -d android
# or
flutter run -d ios
```
Accept the system camera permission prompt when the app opens.

---

## 3. Interface Tour

```
┌──────────────────────────────────────────────────────────────┐
│  🎯 Coffee Mug (92%)                 22 ms • 18 FPS  ☀️ / 🌙 │  ◄── Decision Status Bar
├──────────────────────────────────────────────────────────────┤
│                                                              │
│                         ┌────────┐                           │
│                         │   🎯   │                           │  ◄── Camera Viewfinder
│                         │ Reticle│                           │      & Focus Target
│                         └────────┘                           │
│                                                              │
├──────────────────────────────────────────────────────────────┤
│  Monitored Classes (3)                  [+ Add Class]  [ ⋮ ] │  ◄── Classes Header
├──────────────────────────────────────────────────────────────┤
│  ● Target Object A       16 samples                          │
│    Probability: 92%      ██████████░░  [Hold to Train]  [ ⋮ ]│  ◄── Class Progress Tile
├──────────────────────────────────────────────────────────────┤
│  ● Target Object B        8 samples                          │
│    Probability:  8%      █░░░░░░░░░░░  [Hold to Train]  [ ⋮ ]│
├──────────────────────────────────────────────────────────────┤
│  ● Background / Empty    12 samples                          │
│    Probability:  0%      ░░░░░░░░░░░░  [Hold to Train]  [ ⋮ ]│
└──────────────────────────────────────────────────────────────┘
```

### Key Elements:
1. **Decision Status Bar**:
   - **Leading Indicator**: Color-coded pulse dot indicating detection status (Green = Confident, Amber = Moderate, Grey = Uncertain).
   - **Winner Label**: The active winning class name and confidence score (e.g., `Coffee Mug (92%)`).
   - **Telemetry Pill**: Real-time inference latency (e.g. `22 ms`) and live stream frame rate (e.g. `18 FPS`).
2. **Camera Viewfinder**:
   - **Targeting Reticle**: The square bracket outline in the center ($224 \times 224$ pixels) indicates the exact visual area analyzed by the classifier.
3. **Monitored Classes Panel**:
   - **Probability Bar**: Animated horizontal bar displaying live probability ($0\% - 100\%$) for each class.
   - **Sample Counter**: Displays the number of recorded training vectors (e.g., `16 samples`).
   - **Hold to Train Button**: The interactive button you hold down to stream training samples into that class.

---

## 4. How to Train Classes Live (Step-by-Step)

Training a new object takes under **3 seconds**. Follow this three-step workflow for best results:

### Step 1: Train First Object (e.g., Your Coffee Mug)
1. Place your coffee mug in front of the camera and center it inside the **targeting reticle**.
2. Press and hold the **Hold to Train** button on **Target Object A**.
3. While holding the button, rotate or tilt the mug slightly so the camera captures 10–20 samples from different angles.
4. Release the button. The badge will show e.g. `15 samples`.

### Step 2: Train Second Object (e.g., Your Smartphone)
1. Point the camera at your smartphone, centering it in the reticle.
2. Press and hold **Hold to Train** on **Target Object B** for 1–2 seconds.
3. Release the button.

### Step 3: Train the Background / Empty Class (Crucial!)
1. Point your camera at an empty desk or the wall (with no objects inside the reticle).
2. Press and hold **Hold to Train** on the **Background / Empty** class to capture 10–15 samples.
3. **Why this matters**: Teaching the model what "empty" looks like prevents it from guessing an object when nothing is there!

### Testing Your Classifier
- Move your coffee mug into the reticle: Watch the **Target Object A** bar jump to $90\%+$ and the status bar turn emerald green.
- Move your phone into view: Watch the **Target Object B** bar take over.
- Pull both away: The **Background** bar activates, keeping the decision clean.

---

## 5. Managing & Customizing Classes

### Add a New Class
1. Tap the **+ Add Class** button in the classes header.
2. Type a name (e.g., *Water Bottle*, *Thumbs Up*, *Blue Pen*).
3. Select an accent color from the 8-color palette (Emerald, Sky Blue, Indigo, Purple, Pink, Rose, Amber, Teal).
4. Tap **Add Class**. It immediately appears in the list ready to be trained.

### Rename a Class
1. Tap the three-dot menu (**⋮**) on any class tile.
2. Select **Rename**.
3. Update the name or color and tap **Save**.

### Clear Training Samples
- To reset training for one class: Tap its three-dot menu (**⋮**) and choose **Clear Samples**.
- To clear all classes: Tap the header menu (**⋮**) and choose **Clear All Samples**.

### Reset Everything to Default
Tap the header menu (**⋮**) and select **Reset Classes to Default** to restore the three initial classes.

---

## 6. Light & Dark Mode

The app features a complete dual-theme design optimized for day and night environments:

- **Toggle**: Tap the **Sun (☀️)** or **Moon (🌙)** icon located in the top-right corner of the **Decision Status Bar** or the **Classes Header**.
- **Dark Mode**: Deep slate aesthetic (`#0F172A`) that reduces glare and power consumption on OLED displays.
- **Light Mode**: Crisp, clean off-white palette (`#F8FAFC`) with high-contrast text and vibrant progress bars.

---

## 7. Camera Controls

- **Switching Cameras (Mobile)**: If your device has multiple cameras (front/rear), tap the **Flip Camera** icon in the Decision Status Bar to toggle between selfie and rear viewpoints.
- **External Webcams (macOS)**: If you connect a USB webcam or continuity camera, the app automatically selects the active camera feed.

---

## 8. Tips for Maximum Recognition Accuracy

| Factor | Best Practice | What to Avoid |
| :--- | :--- | :--- |
| **Object Placement** | Fill 50%–80% of the center reticle square. | Holding the object so far away that it only fills 5% of the frame. |
| **Angle Variety** | Rotate the object slightly while holding the train button. | Recording 30 samples of only one rigid angle. |
| **Background Separation** | Train a dedicated "Background" class with no target objects present. | Forgetting to train a background class, leading to false positives. |
| **Lighting** | Train in consistent lighting similar to where you will test. | Training under bright daylight and testing in a dark room. |
| **Sample Count** | 10 to 20 samples per class is the sweet spot. | 1 sample (too fragile) or 500 samples (unnecessary overhead). |

---

## 9. Frequently Asked Questions & Troubleshooting

### Q: Why does the status bar say "Simulated Feed"?
**A**: This indicator appears when the app cannot detect an active physical camera (for example, inside an iOS simulator, an Android emulator without virtual webcam forwarding, or a headless machine). The app automatically generates a test pattern so you can still test training, probability bars, and class management.

### Q: Why is confidence low (under 50%) when looking at my object?
**A**:
1. You may have only recorded 1–2 samples. Try holding the train button for another second to capture 10–15 samples from different angles.
2. The object might be outside the center reticle. Move the object directly into the center square.
3. If two objects look very similar (e.g., two black pens), record a few more samples emphasizing their unique features.

### Q: Do I need an internet connection?
**A**: No! The app operates 100% offline. The Google MediaPipe MobileNetV3 model is bundled locally, and all embeddings and similarity calculations run on your device's hardware.

### Q: Are my photos or video saved to disk?
**A**: No. Camera frames are processed in memory and immediately discarded. Only abstract 1024-dimensional mathematical vectors are stored in memory during your session.
