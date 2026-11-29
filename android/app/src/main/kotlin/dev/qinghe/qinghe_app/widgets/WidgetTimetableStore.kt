package dev.qinghe.qinghe_app.widgets

import android.content.Context
import android.util.AtomicFile
import org.json.JSONException
import org.json.JSONObject
import java.io.File
import java.io.IOException
import java.time.LocalDate
import java.time.format.DateTimeParseException
import java.time.temporal.ChronoUnit
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow

internal data class WidgetLesson(
    val name: String,
    val location: String,
    val weekday: Int,
    val startPeriod: Int,
    val endPeriod: Int,
    val colorIndex: Int,
)

internal data class WidgetWeek(
    val number: Int?,
    val periodStarts: List<String>,
    val lessons: List<WidgetLesson>,
    val style: WidgetWeekStyle,
)

internal object WidgetTimetableStore {
    private val revision = MutableStateFlow(0L)
    val updates: StateFlow<Long> = revision

    private fun file(context: Context) =
        AtomicFile(File(context.noBackupFilesDir, "timetable-widget.json"))

    private fun readSnapshot(context: Context) =
        JSONObject(file(context).readFully().toString(Charsets.UTF_8))

    @Synchronized
    fun replace(context: Context, snapshot: String) {
        val target = file(context)
        if (snapshot == "null") {
            target.delete()
        } else {
            val stream = target.startWrite()
            try {
                stream.write(snapshot.toByteArray(Charsets.UTF_8))
                target.finishWrite(stream)
            } catch (error: IOException) {
                target.failWrite(stream)
                throw error
            }
        }
        revision.value++
    }

    @Synchronized
    fun readStyle(context: Context): WidgetWeekStyle = try {
        WidgetWeekStyle(readSnapshot(context).optJSONObject("appearance"))
    } catch (_: IOException) {
        WidgetWeekStyle()
    } catch (_: JSONException) {
        WidgetWeekStyle()
    }

    @Synchronized
    fun readWeek(context: Context, weekStart: LocalDate): WidgetWeek? = try {
        val snapshot = readSnapshot(context)
        val firstDay = LocalDate.parse(snapshot.getString("firstDay"))
        val elapsed = ChronoUnit.DAYS.between(firstDay, weekStart)
        val periodCount = snapshot.getInt("periodCount")
        val starts = snapshot.optJSONArray("periodStarts")
        val periodStarts = List(periodCount) { starts?.optString(it).orEmpty() }
        val style = WidgetWeekStyle(snapshot.optJSONObject("appearance"))
        if (elapsed < 0 || elapsed >= snapshot.getInt("weekCount") * 7L) {
            WidgetWeek(null, periodStarts, emptyList(), style)
        } else {
            val week = (elapsed / 7).toInt() + 1
            val entries = snapshot.getJSONArray("lessons")
            val lessons = buildList {
                for (index in 0 until entries.length()) {
                    val item = entries.getJSONObject(index)
                    val weeks = item.getJSONArray("weeks")
                    if ((0 until weeks.length()).none { weeks.getInt(it) == week }) continue
                    add(
                        WidgetLesson(
                            name = item.getString("name"),
                            location = item.getString("location"),
                            weekday = item.getInt("weekday"),
                            startPeriod = item.getInt("startPeriod"),
                            endPeriod = item.getInt("endPeriod"),
                            colorIndex = item.optInt("colorIndex"),
                        ),
                    )
                }
            }.sortedBy(WidgetLesson::startPeriod)
            WidgetWeek(week, periodStarts, lessons, style)
        }
    } catch (_: IOException) {
        null
    } catch (_: JSONException) {
        null
    } catch (_: DateTimeParseException) {
        null
    }
}
