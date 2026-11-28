import AVFoundation
import Foundation
import MediaPlayer
import UIKit

class AudioChannelPlugin {
    static func pauseMedia() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback, mode: .default, options: [])
            try session.setActive(true)
            try session.setActive(false)
        } catch {
            print("AudioChannelPlugin: Failed to update AVAudioSession: \(error.localizedDescription)")
        }

        if Thread.isMainThread {
            MPMusicPlayerController.systemMusicPlayer.pause()
        } else {
            DispatchQueue.main.async {
                MPMusicPlayerController.systemMusicPlayer.pause()
            }
        }
    }

    static func setVolume(_ level: Double) {
        let clampedLevel = Float(max(0.0, min(1.0, level)))
        DispatchQueue.main.async {
            let volumeView = MPVolumeView(frame: .zero)
            if let slider = volumeView.subviews.first(where: { $0 is UISlider }) as? UISlider {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.01) {
                    _ = volumeView
                    slider.value = clampedLevel
                }
            }
        }
    }
}
