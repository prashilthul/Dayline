package com.prash.dayline

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.prash.dayline/widget")
            .setMethodCallHandler { call, result ->
                if (call.method != "reveal") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                // The launcher's own home animation takes a moment; let it
                // finish so the plate is not lifting behind it.
                DaylineWidget.reveal(this, 420L)
                result.success(null)
            }
    }
}
