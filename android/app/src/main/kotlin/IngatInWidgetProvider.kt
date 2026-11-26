package com.ingatin.ingatin

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.content.res.Configuration
import android.graphics.Color
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

// Reads the rows that WidgetSyncService (lib/services/widget_sync_service.dart) saves.
class IngatInWidgetProvider : HomeWidgetProvider() {
    private val rowIds = intArrayOf(R.id.widget_row_0, R.id.widget_row_1, R.id.widget_row_2)
    private val timeIds = intArrayOf(R.id.widget_time_0, R.id.widget_time_1, R.id.widget_time_2)
    private val dayIds = intArrayOf(R.id.widget_day_0, R.id.widget_day_1, R.id.widget_day_2)
    private val titleIds = intArrayOf(R.id.widget_title_0, R.id.widget_title_1, R.id.widget_title_2)
    private val metaIds = intArrayOf(R.id.widget_meta_0, R.id.widget_meta_1, R.id.widget_meta_2)

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        // Builds before v1.0 saved the count as an Int.
        val rawCount = runCatching { widgetData.getString("widget_count", "0")?.toIntOrNull() }.getOrNull()
            ?: runCatching { widgetData.getInt("widget_count", 0) }.getOrDefault(0)
        val count = rawCount.coerceIn(0, rowIds.size)
        val colors = WidgetColors.resolve(context, widgetData)

        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.ingatin_widget)
            views.setInt(R.id.widget_bg, "setColorFilter", colors.bg)
            views.setInt(R.id.widget_icon, "setColorFilter", colors.accent)
            views.setTextColor(R.id.widget_heading, colors.accent)
            views.setTextColor(R.id.widget_summary, colors.muted)
            views.setTextColor(R.id.widget_empty, colors.muted)
            views.setTextViewText(R.id.widget_summary, widgetData.getString("widget_summary", ""))

            for (i in rowIds.indices) {
                if (i < count) {
                    views.setViewVisibility(rowIds[i], View.VISIBLE)
                    views.setTextViewText(timeIds[i], widgetData.getString("widget_time_$i", ""))
                    views.setTextViewText(dayIds[i], widgetData.getString("widget_day_$i", ""))
                    views.setTextViewText(titleIds[i], widgetData.getString("widget_title_$i", ""))
                    views.setTextViewText(metaIds[i], widgetData.getString("widget_meta_$i", ""))
                    val alert = widgetData.getString("widget_alert_$i", "0") == "1"
                    views.setTextColor(timeIds[i], if (alert) colors.danger else colors.accent)
                    views.setTextColor(dayIds[i], colors.muted)
                    views.setTextColor(titleIds[i], colors.text)
                    views.setTextColor(metaIds[i], colors.muted)
                } else {
                    views.setViewVisibility(rowIds[i], View.GONE)
                }
            }
            views.setViewVisibility(R.id.widget_empty, if (count == 0) View.VISIBLE else View.GONE)

            context.packageManager.getLaunchIntentForPackage(context.packageName)?.let { launch ->
                val pending = PendingIntent.getActivity(
                    context,
                    0,
                    launch,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                )
                views.setOnClickPendingIntent(android.R.id.background, pending)
            }

            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}

// Theme colors saved by WidgetSyncService.syncTheme, with the bundled light/dark colors as fallback.
private class WidgetColors(val bg: Int, val text: Int, val muted: Int, val accent: Int, val danger: Int) {
    companion object {
        fun resolve(context: Context, data: SharedPreferences): WidgetColors {
            val systemDark = (context.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK) ==
                Configuration.UI_MODE_NIGHT_YES
            val dark = when (data.getString("widget_mode", "system")) {
                "dark" -> true
                "light" -> false
                else -> systemDark
            }
            val prefix = if (dark) "d" else "l"
            fun pick(key: String, fallbackRes: Int): Int {
                val saved = runCatching { data.getString("widget_${prefix}_$key", null) }.getOrNull()
                val parsed = saved?.let { runCatching { Color.parseColor(it) }.getOrNull() }
                // The pre-API-23 getter keeps this working whatever minSdk Flutter picks.
                @Suppress("DEPRECATION")
                val fallback = context.resources.getColor(fallbackRes)
                return parsed ?: fallback
            }
            return WidgetColors(
                bg = pick("bg", R.color.widget_bg),
                text = pick("text", R.color.widget_text),
                muted = pick("muted", R.color.widget_muted),
                accent = pick("accent", R.color.widget_accent),
                danger = pick("danger", R.color.widget_danger),
            )
        }
    }
}
