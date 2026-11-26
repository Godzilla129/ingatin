package com.ingatin.ingatin

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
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
        // The pre-API-23 getter keeps this working whatever minSdk Flutter picks.
        @Suppress("DEPRECATION") val accent = context.resources.getColor(R.color.widget_accent)
        @Suppress("DEPRECATION") val danger = context.resources.getColor(R.color.widget_danger)

        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.ingatin_widget)
            views.setTextViewText(R.id.widget_summary, widgetData.getString("widget_summary", ""))

            for (i in rowIds.indices) {
                if (i < count) {
                    views.setViewVisibility(rowIds[i], View.VISIBLE)
                    views.setTextViewText(timeIds[i], widgetData.getString("widget_time_$i", ""))
                    views.setTextViewText(dayIds[i], widgetData.getString("widget_day_$i", ""))
                    views.setTextViewText(titleIds[i], widgetData.getString("widget_title_$i", ""))
                    views.setTextViewText(metaIds[i], widgetData.getString("widget_meta_$i", ""))
                    val alert = widgetData.getString("widget_alert_$i", "0") == "1"
                    views.setTextColor(timeIds[i], if (alert) danger else accent)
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
