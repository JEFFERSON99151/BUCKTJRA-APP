package com.bucktjra.bucktjra_app

import android.content.Intent
import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val bridgeChannelName = "com.bucktjra.app/termux_bridge"
    private val checkChannelName = "bucktjra/termux_check"
    private val bridgeScript = "/data/data/com.termux/files/home/BUCKTJRA-APP/termux_bridge.py"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, checkChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isTermuxInstalled" -> {
                        val installed = try {
                            @Suppress("DEPRECATION")
                            packageManager.getPackageInfo("com.termux", 0)
                            true
                        } catch (_: PackageManager.NameNotFoundException) {
                            false
                        } catch (_: Exception) {
                            false
                        }
                        result.success(installed)
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, bridgeChannelName)
            .setMethodCallHandler { call, result ->
                if (call.method != "startTermuxBridge") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                try {
                    val intent = Intent("com.termux.RUN_COMMAND").apply {
                        setPackage("com.termux")
                        putExtra("com.termux.RUN_COMMAND_PATH", "/data/data/com.termux/files/usr/bin/python")
                        putExtra("com.termux.RUN_COMMAND_ARGUMENTS", arrayOf(bridgeScript))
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