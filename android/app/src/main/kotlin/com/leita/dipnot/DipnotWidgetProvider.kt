package com.leita.dipnot

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

class DipnotWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val quoteText = widgetData.getString(
            "quote_text",
            "Okuduğun kitaptan ilk alıntını + ile yakala ve zihninde canlı tut.",
        ) ?: "Okuduğun kitaptan ilk alıntını + ile yakala."
        val quoteSource = widgetData.getString("quote_source", "Dipnot") ?: "Dipnot"
        val dueCards = widgetData.getInt("due_cards_count", 0)
        val dueTasks = widgetData.getInt("due_tasks_count", 0)

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.dipnot_widget_layout).apply {
                setTextViewText(R.id.widget_quote_text, quoteText)
                setTextViewText(R.id.widget_quote_source, quoteSource)
                setTextViewText(R.id.widget_counts_pill, "$dueCards kart · $dueTasks görev")

                val openTodayIntent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    Uri.parse("dipnot://today"),
                )
                setOnClickPendingIntent(R.id.widget_root, openTodayIntent)

                val quickCaptureIntent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    Uri.parse("dipnot://capture"),
                )
                setOnClickPendingIntent(R.id.widget_add_button, quickCaptureIntent)
            }
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
