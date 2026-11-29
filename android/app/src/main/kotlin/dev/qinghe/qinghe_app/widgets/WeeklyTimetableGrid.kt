package dev.qinghe.qinghe_app.widgets

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Typeface
import android.text.Layout
import android.text.StaticLayout
import android.text.TextPaint
import android.text.TextUtils
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.glance.GlanceModifier
import androidx.glance.appwidget.cornerRadius
import androidx.glance.background
import androidx.glance.layout.Alignment
import androidx.glance.layout.Box
import androidx.glance.layout.Column
import androidx.glance.layout.Row
import androidx.glance.layout.Spacer
import androidx.glance.layout.fillMaxWidth
import androidx.glance.layout.height
import androidx.glance.layout.width
import androidx.glance.text.FontWeight
import androidx.glance.text.Text
import androidx.glance.text.TextStyle
import java.time.LocalDate
import kotlin.math.roundToInt

private const val railWidth = 30f
internal val timetablePeriodHeight = 34.dp
private val weekdays = listOf("一", "二", "三", "四", "五", "六", "日")

@Composable
internal fun TimetableWeekdays(monday: LocalDate, today: LocalDate, style: WidgetWeekStyle) {
    Row(modifier = GlanceModifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
        Spacer(GlanceModifier.width(railWidth.dp))
        weekdays.forEachIndexed { index, name ->
            val date = monday.plusDays(index.toLong())
            val current = date == today
            val foreground = if (current) style.onAccent else style.muted
            Box(GlanceModifier.defaultWeight().height(34.dp), contentAlignment = Alignment.Center) {
                Column(
                    modifier = GlanceModifier.width(28.dp).height(32.dp).cornerRadius(7.dp)
                        .background(if (current) style.accent else style.surface),
                    horizontalAlignment = Alignment.CenterHorizontally,
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Text(name, style = TextStyle(color = foreground, fontSize = 11.sp, fontWeight = FontWeight.Bold))
                    Text("${date.monthValue}/${date.dayOfMonth}", style = TextStyle(color = foreground, fontSize = 8.sp))
                }
            }
        }
    }
}

internal data class TimetableGridRow(val bitmap: Bitmap, val description: String)

internal fun renderTimetableRows(
    context: Context,
    widthDp: Float,
    today: LocalDate,
    monday: LocalDate,
    week: WidgetWeek,
): List<TimetableGridRow> {
    // Bound the bitmap sent to the launcher even for high-density or very wide widgets.
    val scale = context.resources.displayMetrics.density.coerceIn(1f, 1.75f)
    val width = (widthDp.coerceIn(120f, 640f) * scale).roundToInt()
    val rowHeight = (timetablePeriodHeight.value * scale).roundToInt()
    val height = rowHeight * week.periodStarts.size
    val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
    val canvas = Canvas(bitmap)
    val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    val style = week.style
    val rail = railWidth * scale
    val dayWidth = (width - rail) / 7f
    canvas.drawColor(style.surface.getColor(context).toArgb())
    val todayIndex = (0..6).firstOrNull { monday.plusDays(it.toLong()) == today }
    if (todayIndex != null) {
        val left = rail + todayIndex * dayWidth
        paint.color = style.todayColumn.getColor(context).toArgb()
        canvas.drawRoundRect(
            left + scale, 0f, left + dayWidth - scale, height.toFloat(),
            8f * scale, 8f * scale, paint,
        )
    }
    if (style.showGridLines) {
        paint.color = style.line.getColor(context).toArgb()
        for (index in 1 until week.periodStarts.size) {
            val separator = index == 4 || index == 8
            paint.alpha = if (separator) 209 else 122
            paint.strokeWidth = (if (separator) 1.5f else 1f) * scale
            val y = (index * rowHeight).toFloat()
            canvas.drawLine(rail, y, width.toFloat(), y, paint)
        }
    }
    week.periodStarts.forEachIndexed { index, start ->
        val displayTime = style.showTime && start.isNotEmpty()
        val rowTop = index * rowHeight.toFloat()
        paint.color = style.ink.getColor(context).toArgb()
        paint.textSize = 11f * scale
        drawCentered(canvas, (index + 1).toString(), rail / 2, rowTop + rowHeight * if (displayTime) 0.34f else 0.5f, paint)
        if (displayTime) {
            paint.color = style.muted.getColor(context).toArgb()
            paint.textSize = 8f * scale
            drawCentered(canvas, start, rail / 2, rowTop + rowHeight * 0.67f, paint)
        }
    }

    for (day in 1..7) {
        val lessons = week.lessons.filter { it.weekday == day }
        for ((lesson, lane, lanes) in layoutDay(lessons)) {
            val slotWidth = (dayWidth - 2f * scale) / lanes
            val left = rail + (day - 1) * dayWidth + scale + lane * slotWidth
            val top = (lesson.startPeriod - 1) * rowHeight + scale
            val card = RectF(left, top, left + slotWidth, lesson.endPeriod * rowHeight - scale)
            drawCourse(canvas, context, lesson, card, style, scale, paint)
        }
    }

    return week.periodStarts.mapIndexed { index, start ->
        val period = index + 1
        val scheduled = week.lessons.filter { it.startPeriod == period }
        val description = buildList {
            add("第 ${period} 节")
            if (style.showTime && start.isNotEmpty()) add(start)
            scheduled.forEach { add("周${weekdays[it.weekday - 1]} ${it.name}") }
        }.joinToString("，")
        TimetableGridRow(Bitmap.createBitmap(bitmap, 0, index * rowHeight, width, rowHeight), description)
    }
}

private fun drawCentered(canvas: Canvas, label: String, x: Float, y: Float, paint: Paint) {
    paint.textAlign = Paint.Align.CENTER
    canvas.drawText(label, x, y - (paint.ascent() + paint.descent()) / 2, paint)
}

private fun drawCourse(
    canvas: Canvas,
    context: Context,
    lesson: WidgetLesson,
    card: RectF,
    style: WidgetWeekStyle,
    scale: Float,
    paint: Paint,
) {
    val tone = style.course(lesson.colorIndex)
    paint.color = tone.background.getColor(context).toArgb()
    val radius = style.radius.value * scale
    canvas.drawRoundRect(card, radius, radius, paint)
    val contentWidth = (card.width() - 6f * scale).toInt()
    if (contentWidth <= 0) return
    val foreground = tone.foreground.getColor(context).toArgb()
    val textLeft = card.left + 3f * scale
    var textTop = card.top + 4f * scale
    if (style.showTopLine) {
        paint.color = foreground
        canvas.drawRoundRect(
            textLeft, textTop, textLeft + minOf(contentWidth.toFloat(), 14f * scale),
            textTop + 2f * scale, scale, scale, paint,
        )
        textTop += 6f * scale
    }
    val multiplePeriods = lesson.endPeriod > lesson.startPeriod
    val title = sectionText(lesson.name, foreground, 9f * scale, contentWidth, if (multiplePeriods) 3 else 2, true)
    canvas.save()
    canvas.clipRect(card)
    canvas.translate(textLeft, textTop)
    title.draw(canvas)
    canvas.restore()

    if (multiplePeriods && style.showLocation && lesson.location.isNotBlank()) {
        val location = sectionText(lesson.location, foreground, 8f * scale, contentWidth, 1, false)
        val bottom = card.bottom - 4f * scale - location.height
        if (bottom > textTop + title.height) {
            canvas.save()
            canvas.translate(textLeft, bottom)
            location.draw(canvas)
            canvas.restore()
        }
    }
}

private fun sectionText(
    label: String,
    foreground: Int,
    textSize: Float,
    width: Int,
    lines: Int,
    bold: Boolean,
): StaticLayout {
    val textPaint = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
        color = foreground
        this.textSize = textSize
        typeface = if (bold) Typeface.DEFAULT_BOLD else Typeface.DEFAULT
    }
    return StaticLayout.Builder.obtain(label, 0, label.length, textPaint, width)
        .setAlignment(Layout.Alignment.ALIGN_NORMAL)
        .setIncludePad(false)
        .setMaxLines(lines)
        .setEllipsize(TextUtils.TruncateAt.END)
        .build()
}

private data class CoursePlacement(val lesson: WidgetLesson, val lane: Int, val laneCount: Int)

private fun layoutDay(lessons: List<WidgetLesson>): List<CoursePlacement> = buildList {
    val group = mutableListOf<Pair<WidgetLesson, Int>>()
    val laneEnds = mutableListOf<Int>()
    var groupEnd = 0

    fun finishGroup() {
        for ((lesson, lane) in group) add(CoursePlacement(lesson, lane, laneEnds.size))
        group.clear()
        laneEnds.clear()
    }

    // Reuse the same overlap rule as the application timetable layout.
    for (lesson in lessons.sortedBy(WidgetLesson::startPeriod)) {
        if (lesson.startPeriod > groupEnd && group.isNotEmpty()) finishGroup()
        val freeLane = laneEnds.indexOfFirst { it < lesson.startPeriod }
        if (freeLane >= 0) {
            laneEnds[freeLane] = lesson.endPeriod
            group.add(lesson to freeLane)
        } else {
            group.add(lesson to laneEnds.size)
            laneEnds.add(lesson.endPeriod)
        }
        groupEnd = maxOf(groupEnd, lesson.endPeriod)
    }
    finishGroup()
}
