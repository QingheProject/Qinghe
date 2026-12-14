package dev.qinghe.qinghe_app.widgets

import android.content.Context
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.produceState
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.glance.GlanceId
import androidx.glance.GlanceModifier
import androidx.glance.action.Action
import androidx.glance.action.clickable
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.GlanceAppWidgetReceiver
import androidx.glance.appwidget.action.actionStartActivity
import androidx.glance.appwidget.appWidgetBackground
import androidx.glance.appwidget.cornerRadius
import androidx.glance.appwidget.lazy.LazyColumn
import androidx.glance.appwidget.provideContent
import androidx.glance.background
import androidx.glance.layout.Alignment
import androidx.glance.layout.Box
import androidx.glance.layout.Column
import androidx.glance.layout.Row
import androidx.glance.layout.Spacer
import androidx.glance.layout.fillMaxSize
import androidx.glance.layout.fillMaxWidth
import androidx.glance.layout.height
import androidx.glance.layout.padding
import androidx.glance.layout.width
import androidx.glance.text.FontWeight
import androidx.glance.text.Text
import androidx.glance.text.TextAlign
import androidx.glance.text.TextStyle
import dev.qinghe.qinghe_app.openSectionIntent
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.time.LocalDate

class TodayLessonsWidgetReceiver : GlanceAppWidgetReceiver() {
    override val glanceAppWidget: GlanceAppWidget = TodayLessonsWidget()
}

private data class TodaySnapshot(
    val date: LocalDate,
    val entries: List<TodayEntry>,
    val style: WidgetWeekStyle,
)

private data class TodayEntry(
    val title: String,
    val detail: String,
    val start: String,
    val end: String,
    val tone: WidgetCourseTone,
)

private fun readToday(context: Context, date: LocalDate): TodaySnapshot {
    val day = WidgetTimetableStore.readDay(context, date)
    val style = day?.style ?: WidgetWeekStyle()
    val week = day?.week
    val entries = buildList {
        if (week != null) {
            for (lesson in week.lessons) {
                if (lesson.weekday != date.dayOfWeek.value) continue
                val periods = if (lesson.startPeriod == lesson.endPeriod) "第 ${lesson.startPeriod} 节"
                    else "第 ${lesson.startPeriod}–${lesson.endPeriod} 节"
                val detail = if (style.showLocation && lesson.location.isNotBlank()) "$periods · ${lesson.location}"
                    else periods
                add(
                    TodayEntry(
                        lesson.name,
                        detail,
                        week.periodStarts.getOrNull(lesson.startPeriod - 1).orEmpty(),
                        week.periodEnds.getOrNull(lesson.endPeriod - 1).orEmpty(),
                        style.course(lesson.colorIndex),
                    ),
                )
            }
        }
        for (exam in day?.exams.orEmpty()) {
            val detail = buildList {
                if (style.showTime && exam.time.isEmpty()) add("时间待定")
                if (style.showLocation && exam.location.isNotBlank()) add(exam.location)
                if (exam.seat.isNotBlank()) add("座位 ${exam.seat}")
            }.joinToString(" · ")
            add(
                TodayEntry(
                    "考试 · ${exam.name}",
                    detail,
                    exam.time.substringBefore('–'),
                    exam.time.substringAfter('–', ""),
                    WidgetCourseTone(style.examBackground, style.accent),
                ),
            )
        }
    }.sortedBy { it.start.ifEmpty { "24:00" } }
    return TodaySnapshot(date, entries, style)
}

internal class TodayLessonsWidget : GlanceAppWidget() {
    override suspend fun provideGlance(context: Context, id: GlanceId) {
        val open = actionStartActivity(openSectionIntent(context, "today"))
        val initial = withContext(Dispatchers.IO) { readToday(context, LocalDate.now()) }
        provideContent {
            val revision by WidgetTimetableStore.updates.collectAsState()
            val date = LocalDate.now()
            val snapshot by produceState(initial, revision, date) {
                value = withContext(Dispatchers.IO) { readToday(context, date) }
            }
            TodayLessonsContent(snapshot, open)
        }
    }
}

@Composable
private fun TodayLessonsContent(snapshot: TodaySnapshot, open: Action) {
    val style = snapshot.style
    Column(
        GlanceModifier.fillMaxSize().appWidgetBackground()
            .background(style.surface).cornerRadius(24.dp).padding(12.dp),
    ) {
        Row(GlanceModifier.fillMaxWidth().clickable(open), verticalAlignment = Alignment.CenterVertically) {
            Spacer(GlanceModifier.width(3.dp).height(22.dp).background(style.accent).cornerRadius(2.dp))
            Spacer(GlanceModifier.width(8.dp))
            Text("今日课程", GlanceModifier.defaultWeight(),
                style = TextStyle(color = style.ink, fontSize = 16.sp, fontWeight = FontWeight.Bold), maxLines = 1)
            Text("${snapshot.date.monthValue}月${snapshot.date.dayOfMonth}日",
                style = TextStyle(color = style.muted, fontSize = 11.sp), maxLines = 1)
        }
        Spacer(GlanceModifier.height(8.dp))
        if (snapshot.entries.isEmpty()) {
            Box(GlanceModifier.fillMaxWidth().defaultWeight(), contentAlignment = Alignment.Center) {
                Text("课表今天请假啦，去做点喜欢的事吧。",
                    style = TextStyle(color = style.muted, fontSize = 13.sp, textAlign = TextAlign.Center))
            }
        } else {
            LazyColumn(GlanceModifier.fillMaxWidth().defaultWeight()) {
                items(snapshot.entries.size) { index ->
                    TodayEntryRow(snapshot.entries[index], style, open)
                }
            }
        }
    }
}

@Composable
private fun TodayEntryRow(entry: TodayEntry, style: WidgetWeekStyle, open: Action) {
    val tone = entry.tone
    Row(GlanceModifier.fillMaxWidth().padding(bottom = 8.dp).clickable(open)) {
        if (style.showTime) {
            Column(GlanceModifier.width(40.dp).padding(top = 8.dp), horizontalAlignment = Alignment.End) {
                if (entry.start.isNotEmpty()) {
                    Text(entry.start, style = TextStyle(color = style.ink, fontSize = 11.sp, fontWeight = FontWeight.Bold))
                    if (entry.end.isNotEmpty()) Text(entry.end, style = TextStyle(color = style.muted, fontSize = 10.sp))
                }
            }
        }
        Box(GlanceModifier.width(18.dp).padding(top = 12.dp), contentAlignment = Alignment.Center) {
            Spacer(GlanceModifier.width(7.dp).height(7.dp).cornerRadius(4.dp).background(tone.foreground))
        }
        Column(
            GlanceModifier.defaultWeight().background(tone.background).cornerRadius(style.radius)
                .padding(horizontal = 9.dp, vertical = 7.dp),
        ) {
            if (style.showTopLine) {
                Spacer(GlanceModifier.width(14.dp).height(2.dp).cornerRadius(1.dp).background(tone.foreground))
                Spacer(GlanceModifier.height(4.dp))
            }
            Text(entry.title, style = TextStyle(color = tone.foreground, fontSize = 13.sp, fontWeight = FontWeight.Bold), maxLines = 2)
            if (entry.detail.isNotEmpty()) {
                Spacer(GlanceModifier.height(2.dp))
                Text(entry.detail, style = TextStyle(color = style.ink, fontSize = 11.sp), maxLines = 1)
            }
        }
    }
}
