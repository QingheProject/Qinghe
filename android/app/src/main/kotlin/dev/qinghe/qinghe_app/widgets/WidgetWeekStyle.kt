package dev.qinghe.qinghe_app.widgets

import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import androidx.glance.color.ColorProvider
import androidx.glance.unit.ColorProvider as WidgetColor
import org.json.JSONObject

internal data class WidgetCourseTone(val background: WidgetColor, val foreground: WidgetColor)

internal class WidgetWeekStyle(private val colors: JSONObject? = null) {
    val surface = color("surface", 0xFFFFFFFF, 0xFF1A1A1A)
    val ink = color("ink", 0xFF1C1C1C, 0xFFECECEC)
    val muted = color("muted", 0xFF606060, 0xFFA8A8A8)
    val accent = color("accent", 0xFF1F7A5A, 0xFF4FBF91)
    val onAccent = color("onAccent", 0xFFFFFFFF, 0xFF07170F)
    val todayColumn = color("todayColumn", 0x8CDCEEE5, 0x8C1B3429)
    val examBackground = color("examBackground", 0xFFDCEEE5, 0xFF1B3429)
    val line = color("line", 0xFFE3E3E3, 0xFF303030)
    val showTime = colors?.optBoolean("showTime", true) ?: true
    val showGridLines = colors?.optBoolean("showGridLines", true) ?: true
    val showTopLine = colors?.optBoolean("showTopLine", true) ?: true
    val showLocation = colors?.optBoolean("showLocation", true) ?: true
    val radius = (colors?.optDouble("radius", 10.0) ?: 10.0).toFloat().dp

    private val courses = colors?.optJSONArray("courses")

    fun course(index: Int): WidgetCourseTone {
        val count = courses?.length() ?: 0
        val tone = if (count > 0) courses?.optJSONObject(index % count) else null
        return WidgetCourseTone(
            tone?.readColor("background") ?: todayColumn,
            tone?.readColor("foreground") ?: accent,
        )
    }

    private fun color(key: String, day: Long, night: Long): WidgetColor =
        colors?.readColor(key) ?: ColorProvider(day = Color(day), night = Color(night))

    private fun JSONObject.readColor(key: String): WidgetColor? {
        val pair = optJSONArray(key) ?: return null
        if (pair.length() != 2) return null
        return ColorProvider(
            day = Color(pair.getLong(0).toInt()),
            night = Color(pair.getLong(1).toInt()),
        )
    }
}
