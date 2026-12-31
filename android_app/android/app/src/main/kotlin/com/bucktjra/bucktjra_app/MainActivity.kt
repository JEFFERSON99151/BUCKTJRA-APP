package com.bucktjra.bucktjra_app

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "com.bucktjra.app/termux_bridge"
    private val bridgeScript = "/data/data/com.termux/files/home/BUCKTJRA-APP/BUCKTJRA-APP/termux_node/start_bridge.sh"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                if (call.method != "startTermuxBridge") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                try {
                    val intent = Intent("com.termux.RUN_COMMAND").apply {
                        setPackage("com.termux")
                        putExtra("com.termux.RUN_COMMAND_PATH", bridgeScript)
                        putExtra("com.termux.RUN_COMMAND_WORKDIR", "/data/data/com.termux/files/home")
                        putExtra("com.termux.RUN_COMMAND_BACKGROUND", true)
                    }
                    sendBroadcast(intent)
                    result.success(true)
                } catch (_: Exception) {
                    result.success(false)
                }
            }
    }
}
