package com.example.fitness_tracker

import android.appwidget.AppWidgetManager
import android.app.PendingIntent
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

class StepsWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_layout).apply {
                val steps = widgetData.getInt("current_steps", 0)
                val goal = widgetData.getInt("daily_goal", 10000)
                val progress = if (goal > 0) (steps * 100 / goal) else 0

                setTextViewText(R.id.widget_steps, String.format("%,d", steps))
                setTextViewText(R.id.widget_goal, "Goal: ${String.format("%,d", goal)}")
                setProgressBar(R.id.widget_progress, 100, progress, false)

                // Added click behavior to always open the app
                val intent = context.packageManager.getLaunchIntentForPackage(context.packageName)
                val pendingIntent = PendingIntent.getActivity(
                    context, 0, intent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                setOnClickPendingIntent(R.id.widget_root, pendingIntent)
            }

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
