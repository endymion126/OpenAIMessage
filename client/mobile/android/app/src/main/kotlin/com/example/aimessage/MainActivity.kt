package com.example.aimessage

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.example.aimessage/service"
    
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "startForegroundService" -> {
                    val intent = Intent(this, WebSocketService::class.java).apply {
                        action = WebSocketService.ACTION_START
                    }
                    startService(intent)
                    result.success(true)
                }
                "stopForegroundService" -> {
                    val intent = Intent(this, WebSocketService::class.java).apply {
                        action = WebSocketService.ACTION_STOP
                    }
                    startService(intent)
                    result.success(true)
                }
                "isServiceRunning" -> {
                    result.success(WebSocketService.isServiceRunning())
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
    }
}