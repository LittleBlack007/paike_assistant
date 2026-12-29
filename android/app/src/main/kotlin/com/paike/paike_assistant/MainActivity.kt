package com.paike.paike_assistant

import android.content.Context
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val WIDGET_CHANNEL = "com.paike.paike_assistant/widget"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, WIDGET_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method != "updateHolidayWidget") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val args = call.arguments as? Map<*, *> ?: run {
                    result.error("INVALID_ARGS", "Missing widget data", null)
                    return@setMethodCallHandler
                }
                val prefs = getSharedPreferences(
                    HolidayWidgetProvider.PREFS_NAME,
                    Context.MODE_PRIVATE,
                )
                prefs.edit().apply {
                    putString("name", args["name"] as? String ?: "")
                    putString("date_label", args["date_label"] as? String ?: "")
                    putString("lunar_label", args["lunar_label"] as? String ?: "")
                    putInt("target_year", (args["target_year"] as? Number)?.toInt() ?: 0)
                    putInt("target_month", (args["target_month"] as? Number)?.toInt() ?: 1)
                    putInt("target_day", (args["target_day"] as? Number)?.toInt() ?: 1)
                    putString("next_name", args["next_name"] as? String ?: "")
                    putInt("next_year", (args["next_year"] as? Number)?.toInt() ?: 0)
                    putInt("next_month", (args["next_month"] as? Number)?.toInt() ?: 1)
                    putInt("next_day", (args["next_day"] as? Number)?.toInt() ?: 1)
                    putLong("updated_at", (args["updated_at"] as? Number)?.toLong() ?: 0L)
                    apply()
                }
                HolidayWidgetProvider.updateAll(this)
                result.success(null)
            }
    }
}
