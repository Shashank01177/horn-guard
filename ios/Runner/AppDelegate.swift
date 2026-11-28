import UIKit
import Flutter
import AVFoundation
import MediaPlayer

@UIApplicationMain
@objc class AppDelegate: FlutterAppDelegate {
  private let audioChannelName = "com.hornguard/audio"

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)

    if let controller = window?.rootViewController as? FlutterViewController {
      let audioChannel = FlutterMethodChannel(
        name: audioChannelName,
        binaryMessenger: controller.binaryMessenger
      )

      audioChannel.setMethodCallHandler { [weak self] (call: FlutterMethodCall, result: @escaping FlutterResult) in
        guard let self = self else {
          result(FlutterError(code: "UNAVAILABLE", message: "AppDelegate deallocated", details: nil))
          return
        }

        switch call.method {
        case "pauseMedia":
          self.pauseMedia(result: result)
        case "setVolume":
          if let args = call.arguments as? [String: Any],
             let level = args["level"] as? Double {
            self.setVolume(level, result: result)
          } else if let level = call.arguments as? Double {
            self.setVolume(level, result: result)
          } else {
            result(FlutterError(code: "INVALID_ARGUMENT", message: "Expected 'level' double argument", details: nil))
          }
        default:
          result(FlutterMethodNotImplemented)
        }
      }
    }

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  private func pauseMedia(result: @escaping FlutterResult) {
    MPMusicPlayerController.systemMusicPlayer.pause()

    do {
      let audioSession = AVAudioSession.sharedInstance()
      try audioSession.setActive(false, options: .notifyOthersOnDeactivation)
      result(true)
    } catch {
      result(FlutterError(code: "PAUSE_FAILED", message: error.localizedDescription, details: nil))
    }
  }

  private func setVolume(_ level: Double, result: @escaping FlutterResult) {
    let clampedLevel = Float(max(0.0, min(1.0, level)))
    MPVolumeView.setVolume(clampedLevel) { success in
      if success {
        result(true)
      } else {
        result(FlutterError(code: "SET_VOLUME_FAILED", message: "Unable to access system volume slider", details: nil))
      }
    }
  }
}

private extension MPVolumeView {
  static func setVolume(_ volume: Float, completion: @escaping (Bool) -> Void) {
    DispatchQueue.main.async {
      let volumeView = MPVolumeView(frame: .zero)
      guard let slider = volumeView.subviews.first(where: { $0 is UISlider }) as? UISlider else {
        completion(false)
        return
      }

      DispatchQueue.main.asyncAfter(deadline: .now() + 0.01) {
        slider.value = volume
        completion(true)
      }
    }
  }
}
