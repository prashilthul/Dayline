package com.prash.dayline

import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin

/// 4x2 reading surface on the launcher.
///
/// The quote is written by Flutter through home_widget's preference bridge, so
/// the widget never needs to wake the engine to redraw.
class DaylineWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.dayline_widget)
            val prefs = HomeWidgetPlugin.getData(context)

            val text = prefs.getString("quote_text", null)
            val author = prefs.getString("quote_author", null)
            val source = prefs.getString("quote_source", null)
            val showAuthor = prefs.getBoolean("quote_author_visible", true)

            if (text.isNullOrBlank()) {
                views.setTextViewText(R.id.widget_quote, "open dayline to set a key")
                views.setTextViewText(R.id.widget_author, "")
            } else {
                views.setTextViewText(R.id.widget_quote, text)
                val byline = if (!showAuthor) "" else "— $author"
                views.setTextViewText(R.id.widget_author, byline)
            }

            val launch = HomeWidgetLaunchIntent.getActivity(
                context,
                MainActivity::class.java,
            )
            views.setOnClickPendingIntent(R.id.widget_root, launch)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}