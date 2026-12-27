package com.example.selfex

import android.media.MediaActionSound
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.example.selfex/camera"
    private var sound: MediaActionSound? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        sound = MediaActionSound()
        sound?.load(MediaActionSound.SHUTTER_CLICK)
        sound?.load(MediaActionSound.START_VIDEO_RECORDING)
        sound?.load(MediaActionSound.STOP_VIDEO_RECORDING)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "playShutterSound" -> {
                    sound?.play(MediaActionSound.SHUTTER_CLICK)
                    result.success(null)
                }
                "playStartRecordSound" -> {
                    sound?.play(MediaActionSound.START_VIDEO_RECORDING)
                    result.success(null)
                }
                "playStopRecordSound" -> {
                    sound?.play(MediaActionSound.STOP_VIDEO_RECORDING)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onDestroy() {
        sound?.release()
        super.onDestroy()
    }
}
