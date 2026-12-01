package com.example.quizvocab2

import android.content.Intent
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "wordweaver/background_audio").setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "start" -> {
                        val json = call.argument<String>("queue") ?: error("Missing queue")
                        require(json.toByteArray(Charsets.UTF_8).size <= 8_000_000) { "Playlist too large" }
                        val file = File(cacheDir, "background-playlist.json")
                        val temporary = File(cacheDir, "background-playlist.tmp")
                        temporary.writeText(json)
                        if (!temporary.renameTo(file)) error("Cannot prepare playlist")
                        val intent = Intent(this, PlaylistSpeechService::class.java).setAction("start")
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) startForegroundService(intent) else startService(intent)
                        result.success(true)
                    }
                    "command" -> {
                        val action = call.argument<String>("action") ?: error("Missing command")
                        if (action !in listOf("pause", "resume", "next", "previous", "stop", "jump")) error("Unknown command")
                        if (PlaylistSpeechService.active) {
                            startService(Intent(this, PlaylistSpeechService::class.java).setAction(action)
                                .putExtra("index", call.argument<Int>("index") ?: 0))
                        }
                        result.success(true)
                    }
                    "state" -> result.success(PlaylistSpeechService.snapshot())
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("BACKGROUND_AUDIO", e.message ?: "Background audio failed", null)
            }
        }
    }
}
