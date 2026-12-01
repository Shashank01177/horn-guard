package com.hornguard.horn_stopper

import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.os.Build
import android.os.Bundle
import android.view.KeyEvent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
  private val CHANNEL = "com.hornguard/audio"
  private var audioFocusRequest: AudioFocusRequest? = null

  override fun onCreate(savedInstanceState: Bundle?) {
    super.onCreate(savedInstanceState)
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
      val channel = NotificationChannel(
        "horn_guard_alerts",
        "Horn Guard Alerts",
        NotificationManager.IMPORTANCE_HIGH
      ).apply {
        enableLights(true)
        lightColor = Color.RED
        enableVibration(true)
      }
      val notificationManager =
        getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
      notificationManager.createNotificationChannel(channel)
    }
  }

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
      .setMethodCallHandler { call, result ->
        val am = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        when (call.method) {
          "pauseMedia" -> {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
              val focusReq =
                AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT).build()
              audioFocusRequest = focusReq
              am.requestAudioFocus(focusReq)
              am.abandonAudioFocusRequest(focusReq)
            } else {
              @Suppress("DEPRECATION")
              am.requestAudioFocus(
                null,
                AudioManager.STREAM_MUSIC,
                AudioManager.AUDIOFOCUS_GAIN_TRANSIENT
              )
              @Suppress("DEPRECATION")
              am.abandonAudioFocus(null)
            }
            sendMediaKey(am, KeyEvent.KEYCODE_MEDIA_PAUSE)
            result.success(true)
          }
          "resumeMedia" -> {
            sendMediaKey(am, KeyEvent.KEYCODE_MEDIA_PLAY)
            result.success(true)
          }
          else -> result.notImplemented()
        }
      }
  }

  private fun sendMediaKey(am: AudioManager, keyCode: Int) {
    val downEvent = KeyEvent(KeyEvent.ACTION_DOWN, keyCode)
    val upEvent = KeyEvent(KeyEvent.ACTION_UP, keyCode)
    am.dispatchMediaKeyEvent(downEvent)
    am.dispatchMediaKeyEvent(upEvent)

    val down = Intent(Intent.ACTION_MEDIA_BUTTON)
      .putExtra(Intent.EXTRA_KEY_EVENT, downEvent)
    val up = Intent(Intent.ACTION_MEDIA_BUTTON)
      .putExtra(Intent.EXTRA_KEY_EVENT, upEvent)
    sendOrderedBroadcast(down, null)
    sendOrderedBroadcast(up, null)
  }
}