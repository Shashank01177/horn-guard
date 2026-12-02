# Horn Guard 🚂🛑

A Flutter app that runs continuously in the background, listens for horn sounds and your custom recorded voice/audio triggers, automatically **pauses** any music or video playing (instead of muting), and sends a notification showing the exact **reason** you typed.

## 📱 Download Android APK

👉 **[Download Horn Guard APK (v1.0.0)](https://github.com/Shashank01177/horn-guard/releases/download/v1.0.0/app-release.apk)**

- Releases page: https://github.com/Shashank01177/horn-guard/releases/latest
- Direct APK URL: `https://github.com/Shashank01177/horn-guard/releases/download/v1.0.0/app-release.apk`

### How to Install on Android
1. Tap the **Download Horn Guard APK** link above on your phone.
2. Open the downloaded `app-release.apk`.
3. If prompted, allow **Install from unknown sources** in your phone settings.
4. Grant **Microphone** and **Notification** permissions when starting the listener.

## ✨ Features
- **Continuous Background Listening** — Keeps monitoring via a foreground service even when you switch apps or watch videos.
- **Multiple Custom Audio Triggers** — Record as many sounds/voices as you want (e.g., your mom calling your name, doorbell, alarm).
- **Custom Reason Message per Recording** — Below each audio recording, type the exact reason (e.g., *"Mom is calling you!"*). When detected, the notification pops up with that exact message.
- **Smart Media Pause (No Mute)** — Pauses your video or music playback directly so you never miss what you were watching or listening to.
- **Real-Time Horn Detection** — Uses Google's YAMNet TFLite audio classifier to detect vehicle/train horns.
- **Configurable Sensitivity** — Adjust detection sensitivity globally and per custom trigger.

## 🛠️ Build from Source

### 1. Download YAMNet Model
Place `yamnet.tflite` at `assets/models/yamnet.tflite`:
```bash
curl -fSL -o assets/models/yamnet.tflite \
  "https://storage.googleapis.com/mediapipe-models/audio_classifier/yamnet/float32/1/yamnet.tflite"
```

### 2. Install Dependencies & Run
```bash
flutter pub get
flutter run
```

## 📁 Project Structure
```text
lib/
├── main.dart
├── app.dart
├── models/
│   ├── app_config.dart
│   └── audio_trigger.dart
├── services/
│   ├── audio_classifier.dart
│   ├── audio_controller.dart
│   ├── audio_matcher.dart
│   ├── background_service.dart
│   ├── custom_trigger_service.dart
│   ├── microphone_service.dart
│   └── notification_service.dart
├── screens/
│   ├── home_screen.dart
│   ├── settings_screen.dart
│   └── triggers_screen.dart
└── widgets/
    ├── horn_indicator.dart
    ├── status_card.dart
    └── trigger_card.dart
```
