# Horn Guard 🚂🛑

A Flutter app that continuously listens for horn sounds and automatically pauses your earphone audio.

## Features
- Real-time horn detection using YAMNet (Google's audio classifier)
- Auto-pause Bluetooth/wired earphone audio on horn detection
- Direct phone volume control
- Configurable sensitivity and audio source IDs
- Background service — works with app minimized
- Cross-platform: Android & iOS

## Setup

### 1. Download YAMNet Model
https://tfhub.dev/google/lite-model/yamnet/classification/tflite/1
Place it at: `assets/models/yamnet.tflite`

### 2. Install Dependencies
```bash
flutter pub get
```

### 3. Run
```bash
flutter run
```

## Project Structure
```
lib/
├── main.dart
├── app.dart
├── models/app_config.dart
├── services/
│   ├── audio_classifier.dart
│   ├── audio_controller.dart
│   ├── microphone_service.dart
│   └── background_service.dart
├── screens/
│   ├── home_screen.dart
│   └── settings_screen.dart
└── widgets/
    ├── horn_indicator.dart
    └── status_card.dart
```
