package dev.qinghe.qinghe_app.widgets

import android.content.Context
import androidx.glance.appwidget.updateAll
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch
import java.io.IOException

object TimetableWidgetBridge {
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)

    fun bind(context: Context, messenger: BinaryMessenger) {
        MethodChannel(messenger, "dev.qinghe.qinghe_app/timetable_widgets")
            .setMethodCallHandler { call, result ->
                if (call.method != "replace") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val snapshot = call.arguments as? String
                if (snapshot == null) {
                    result.error("invalid_snapshot", null, null)
                    return@setMethodCallHandler
                }
                scope.launch {
                    try {
                        WidgetTimetableStore.replace(context, snapshot)
                        WeeklyTimetableWidget().updateAll(context)
                        TodayLessonsWidget().updateAll(context)
                        result.success(null)
                    } catch (_: IOException) {
                        result.error("widget_storage_failed", null, null)
                    } catch (_: IllegalStateException) {
                        result.error("widget_refresh_failed", null, null)
                    }
                }
            }
    }
}
