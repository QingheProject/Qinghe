package dev.qinghe.qinghe_app.widgets

import android.content.Context
import androidx.annotation.Keep
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.produceState
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.datastore.preferences.core.Preferences
import androidx.datastore.preferences.core.longPreferencesKey
import androidx.glance.GlanceId
import androidx.glance.GlanceModifier
import androidx.glance.Image
import androidx.glance.ImageProvider
import androidx.glance.LocalSize
import androidx.glance.action.Action
import androidx.glance.action.ActionParameters
import androidx.glance.action.actionParametersOf
import androidx.glance.action.clickable
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.GlanceAppWidgetReceiver
import androidx.glance.appwidget.SizeMode
import androidx.glance.appwidget.action.ActionCallback
import androidx.glance.appwidget.action.actionRunCallback
import androidx.glance.appwidget.action.actionStartActivity
import androidx.glance.appwidget.appWidgetBackground
import androidx.glance.appwidget.cornerRadius
import androidx.glance.appwidget.lazy.LazyColumn
import androidx.glance.appwidget.provideContent
import androidx.glance.appwidget.state.updateAppWidgetState
import androidx.glance.background
import androidx.glance.currentState
import androidx.glance.layout.Alignment
import androidx.glance.layout.Box
import androidx.glance.layout.Column
import androidx.glance.layout.ContentScale
import androidx.glance.layout.Row
import androidx.glance.layout.Spacer
import androidx.glance.layout.fillMaxSize
import androidx.glance.layout.fillMaxWidth
import androidx.glance.layout.height
import androidx.glance.layout.padding
import androidx.glance.layout.width
import androidx.glance.semantics.contentDescription
import androidx.glance.semantics.semantics
import androidx.glance.state.PreferencesGlanceStateDefinition
import androidx.glance.text.FontWeight
import androidx.glance.text.Text
import androidx.glance.text.TextStyle
import dev.qinghe.qinghe_app.openSectionIntent
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.time.LocalDate

private val selectedMonday = longPreferencesKey("selected_monday")
private val weekStep = ActionParameters.Key<Int>("week_step")

internal fun mondayOf(date: LocalDate): LocalDate =
    date.minusDays((date.dayOfWeek.value - 1).toLong())

class WeeklyTimetableWidgetReceiver : GlanceAppWidgetReceiver() {
    override val glanceAppWidget: GlanceAppWidget = WeeklyTimetableWidget()
}

@Keep
class MoveTimetableWeek : ActionCallback {
    override suspend fun onAction(context: Context, glanceId: GlanceId, parameters: ActionParameters) {
        val direction = parameters[weekStep] ?: return
        if (direction != -1 && direction != 1) return
        val currentMonday = mondayOf(LocalDate.now()).toEpochDay()
        updateAppWidgetState(context, glanceId) { preferences ->
            val nextMonday = (preferences[selectedMonday] ?: currentMonday) + direction * 7L
            if (nextMonday == currentMonday) preferences.remove(selectedMonday)
            else preferences[selectedMonday] = nextMonday
        }
        WeeklyTimetableWidget().update(context, glanceId)
    }
}

private data class RenderedWeek(
    val monday: LocalDate,
    val week: WidgetWeek?,
    val rows: List<TimetableGridRow>,
)

internal class WeeklyTimetableWidget : GlanceAppWidget() {
    override val sizeMode = SizeMode.Exact
    override val stateDefinition = PreferencesGlanceStateDefinition

    override suspend fun provideGlance(context: Context, id: GlanceId) {
        val open = actionStartActivity(openSectionIntent(context, "schedule"))
        val initialStyle = withContext(Dispatchers.IO) { WidgetTimetableStore.readStyle(context) }
        provideContent {
            val today = LocalDate.now()
            val monday = currentState<Preferences>()[selectedMonday]?.let(LocalDate::ofEpochDay)
                ?: mondayOf(today)
            val revision by WidgetTimetableStore.updates.collectAsState()
            val width = LocalSize.current.width.value - 24f
            val nightMode = context.resources.configuration.uiMode
            val rendered by produceState<RenderedWeek?>(null, monday, revision, width, nightMode) {
                val week = withContext(Dispatchers.IO) { WidgetTimetableStore.readWeek(context, monday) }
                val rows = withContext(Dispatchers.Default) {
                    if (week?.number == null) emptyList() else renderTimetableRows(context, width, today, monday, week)
                }
                value = RenderedWeek(monday, week, rows)
            }
            val current = rendered
            val visibleMonday = current?.monday ?: monday
            val week = current?.week
            val rows = current?.rows.orEmpty()
            val style = week?.style ?: initialStyle
            Column(
                modifier = GlanceModifier.fillMaxSize().appWidgetBackground()
                    .background(style.surface).cornerRadius(24.dp).padding(12.dp),
            ) {
                WeekHeader(visibleMonday, week, style, open)
                Spacer(GlanceModifier.height(6.dp))
                TimetableWeekdays(visibleMonday, today, style)
                Spacer(GlanceModifier.height(4.dp))
                if (rows.isNotEmpty()) {
                    LazyColumn(modifier = GlanceModifier.fillMaxWidth().defaultWeight()) {
                        items(rows.size) { index ->
                            val row = rows[index]
                            Image(
                                provider = ImageProvider(row.bitmap),
                                contentDescription = row.description,
                                modifier = GlanceModifier.fillMaxWidth().height(timetablePeriodHeight).clickable(open),
                                contentScale = ContentScale.FillBounds,
                            )
                        }
                    }
                } else {
                    Box(GlanceModifier.fillMaxWidth().defaultWeight(), contentAlignment = Alignment.Center) {
                        Text(
                            when {
                                current == null -> "正在读取课表"
                                week == null -> "还没有课表"
                                else -> "本周不在学期内"
                            },
                            style = TextStyle(color = style.muted, fontSize = 13.sp),
                        )
                    }
                }
            }
        }
    }
}

@Composable
private fun WeekHeader(monday: LocalDate, week: WidgetWeek?, style: WidgetWeekStyle, open: Action) {
    val sunday = monday.plusDays(6)
    val dates = "${monday.monthValue}/${monday.dayOfMonth} – ${sunday.monthValue}/${sunday.dayOfMonth}"
    val heading = week?.number?.let { "第 $it 周" } ?: if (week == null) "周次" else "非教学周"
    Row(GlanceModifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
        Row(GlanceModifier.defaultWeight().clickable(open), verticalAlignment = Alignment.CenterVertically) {
            Spacer(GlanceModifier.width(3.dp).height(28.dp).background(style.accent).cornerRadius(2.dp))
            Spacer(GlanceModifier.width(8.dp))
            Column(modifier = GlanceModifier.defaultWeight()) {
                Text(heading, style = TextStyle(color = style.ink, fontSize = 16.sp, fontWeight = FontWeight.Bold))
                Text(dates, style = TextStyle(color = style.muted, fontSize = 11.sp), maxLines = 1)
            }
        }
        WeekButton("‹", "上一周", -1, style)
        Spacer(GlanceModifier.width(6.dp))
        WeekButton("›", "下一周", 1, style)
    }
}

@Composable
private fun WeekButton(symbol: String, label: String, direction: Int, style: WidgetWeekStyle) {
    Box(
        modifier = GlanceModifier.width(34.dp).height(34.dp).cornerRadius(10.dp)
            .background(style.todayColumn)
            .semantics { contentDescription = label }
            .clickable(actionRunCallback<MoveTimetableWeek>(actionParametersOf(weekStep to direction))),
        contentAlignment = Alignment.Center,
    ) {
        Text(symbol, style = TextStyle(color = style.accent, fontSize = 21.sp, fontWeight = FontWeight.Bold))
    }
}
