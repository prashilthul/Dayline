package com.prash.dayline

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin
import org.json.JSONArray
import kotlin.random.Random

/// 5x2 reading surface on the launcher.
///
/// The quote and the palette are written by Flutter through home_widget's
/// preference bridge, so the widget keeps the app's own theme and the widget
/// never needs to wake the engine to redraw. The two buttons read and write
/// the same preferences: `next` walks the cached pool without opening the app,
/// and the app adopts whatever the widget last showed.
class DaylineWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        DaylineWidget.showQuote(context)
    }
}

/// The buttons live outside the Flutter engine on purpose: a tap should not
/// wait for the app to start.
class WidgetActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != DaylineWidget.ACTION_NEXT) return
        // Hold the receiver open while the day-line draws; the whole sequence
        // is short, and finishing early would let the process be killed with
        // the preloader still on screen.
        val pending = goAsync()
        DaylineWidget.next(context)
        DaylineWidget.animate(context, pending::finish)
    }
}

object DaylineWidget {
    const val ACTION_NEXT = "com.prash.dayline.action.WIDGET_NEXT"

    private const val FRAMES = 9
    private const val FRAME_MS = 42L

    fun ids(context: Context): IntArray =
        AppWidgetManager.getInstance(context)
            .getAppWidgetIds(ComponentName(context, DaylineWidgetProvider::class.java))

    /// The settled state: quote, author, buttons.
    fun showQuote(context: Context) {
        val prefs = HomeWidgetPlugin.getData(context)
        val views = chrome(context, prefs)
        val text = prefs.getString("quote_text", null)
        val author = prefs.getString("quote_author", null)
        val showAuthor = prefs.getBoolean("quote_author_visible", true)
        val ink = color(prefs.getString("widget_ink", null), R.color.widget_ink)
        val dim = color(prefs.getString("widget_dim", null), R.color.widget_ink_dim)

        views.setViewVisibility(R.id.widget_loading, View.GONE)
        views.setViewVisibility(R.id.widget_quote, View.VISIBLE)
        if (text.isNullOrBlank()) {
            views.setTextViewText(R.id.widget_quote, context.getString(R.string.widget_placeholder))
            views.setTextColor(R.id.widget_quote, dim)
            views.setViewVisibility(R.id.widget_author, View.GONE)
        } else {
            views.setTextViewText(R.id.widget_quote, text)
            views.setTextColor(R.id.widget_quote, ink)
            if (showAuthor && !author.isNullOrBlank()) {
                views.setTextViewText(R.id.widget_author, "— $author")
                views.setViewVisibility(R.id.widget_author, View.VISIBLE)
            } else {
                views.setViewVisibility(R.id.widget_author, View.GONE)
            }
        }
        push(context, views)
    }

    /// Walk to another quote already on the device. The app picks this up the
    /// next time it comes to the front, so the widget and the reader agree.
    fun next(context: Context) {
        val prefs = HomeWidgetPlugin.getData(context)
        val pool = pool(prefs)
        if (pool.length() < 2) return
        val current = prefs.getString("quote_text", null)
        val choices = (0 until pool.length())
            .filter { pool.getJSONObject(it).optString("text") != current }
        if (choices.isEmpty()) return
        val pick = pool.getJSONObject(choices[Random.nextInt(choices.size)])
        prefs.edit()
            .putString("quote_text", pick.optString("text"))
            .putString("quote_author", pick.optString("author"))
            .putString("quote_source", pick.optString("source"))
            .putString("quote_id", pick.optString("id"))
            .apply()
    }

    /// Draw the day-line, then settle on the quote the button chose.
    fun animate(context: Context, done: () -> Unit) {
        if (ids(context).isEmpty()) {
            done()
            return
        }
        val handler = Handler(Looper.getMainLooper())
        var frame = 0
        val step = object : Runnable {
            override fun run() {
                if (frame > FRAMES) {
                    showQuote(context)
                    done()
                    return
                }
                val prefs = HomeWidgetPlugin.getData(context)
                push(context, loading(context, prefs, frame / FRAMES.toFloat()))
                frame++
                handler.postDelayed(this, FRAME_MS)
            }
        }
        step.run()
    }

    private fun loading(context: Context, prefs: SharedPreferences, t: Float): RemoteViews {
        val views = chrome(context, prefs)
        val ink = color(prefs.getString("widget_ink", null), R.color.widget_ink)
        val live = color(prefs.getString("widget_live", null), R.color.widget_live)
        views.setViewVisibility(R.id.widget_quote, View.INVISIBLE)
        views.setViewVisibility(R.id.widget_author, View.GONE)
        // The action is already running, so the actions step out of the way.
        views.setViewVisibility(R.id.widget_next, View.INVISIBLE)
        views.setViewVisibility(R.id.widget_open, View.INVISIBLE)
        views.setViewVisibility(R.id.widget_loading, View.VISIBLE)
        views.setImageViewBitmap(R.id.widget_loading, dayLine(ink, live, t))
        return views
    }

    /// Background, tinted icons and the three tap targets.
    private fun chrome(context: Context, prefs: SharedPreferences): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.dayline_widget)
        val bg = color(prefs.getString("widget_bg", null), R.color.widget_bg)
        val ink = color(prefs.getString("widget_ink", null), R.color.widget_ink)

        // RemoteViews cannot carry a rounded drawable, and launchers round the
        // widget corners themselves, so a flat colour is the right shape.
        views.setInt(R.id.widget_root, "setBackgroundColor", bg)
        val open = HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java)
        views.setOnClickPendingIntent(R.id.widget_root, open)
        views.setOnClickPendingIntent(R.id.widget_open, open)
        views.setOnClickPendingIntent(R.id.widget_next, nextIntent(context))
        views.setViewVisibility(R.id.widget_open, View.VISIBLE)

        val icon = (24 * context.resources.displayMetrics.density).toInt()
        views.setImageViewBitmap(R.id.widget_next, tinted(context, R.drawable.ic_widget_next, ink, icon))
        views.setImageViewBitmap(R.id.widget_open, tinted(context, R.drawable.ic_widget_open, ink, icon))
        views.setViewVisibility(
            R.id.widget_next,
            if (pool(prefs).length() > 1) View.VISIBLE else View.INVISIBLE,
        )
        return views
    }

    private fun push(context: Context, views: RemoteViews) {
        val manager = AppWidgetManager.getInstance(context)
        for (id in ids(context)) manager.updateAppWidget(id, views)
    }

    private fun nextIntent(context: Context): PendingIntent {
        val intent = Intent(context, WidgetActionReceiver::class.java).setAction(ACTION_NEXT)
        var flags = PendingIntent.FLAG_UPDATE_CURRENT
        if (Build.VERSION.SDK_INT >= 23) flags = flags or PendingIntent.FLAG_IMMUTABLE
        return PendingIntent.getBroadcast(context, 7, intent, flags)
    }

    /// One frame of the day-line: an ink stroke drawing itself, a green dot at
    /// the tip. Same motif as the app icon, so the wait feels like dayline.
    private fun dayLine(ink: Int, live: Int, t: Float): Bitmap {
        val w = 900
        val h = 132
        val bitmap = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        val y = h * 0.5f
        val x0 = w * 0.04f
        val x1 = w * 0.96f
        val tip = x0 + (x1 - x0) * (0.04f + 0.96f * t)

        val stroke = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = ink
            style = Paint.Style.STROKE
            strokeWidth = h * 0.075f
            strokeCap = Paint.Cap.ROUND
        }
        val path = Path()
        path.moveTo(x0, y + h * 0.05f)
        path.cubicTo(
            x0 + (tip - x0) * 0.4f,
            y - h * 0.16f,
            x0 + (tip - x0) * 0.75f,
            y + h * 0.14f,
            tip,
            y,
        )
        canvas.drawPath(path, stroke)
        canvas.drawCircle(
            tip,
            y,
            h * 0.085f,
            Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = live
                style = Paint.Style.FILL
            },
        )
        return bitmap
    }

    private fun tinted(context: Context, res: Int, tint: Int, size: Int): Bitmap {
        val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        context.getDrawable(res)?.mutate()?.let { drawable ->
            drawable.setTint(tint)
            drawable.setBounds(0, 0, size, size)
            drawable.draw(Canvas(bitmap))
        }
        return bitmap
    }

    private fun pool(prefs: SharedPreferences): JSONArray = runCatching {
        JSONArray(prefs.getString("widget_pool", "[]"))
    }.getOrDefault(JSONArray())

    /// A saved hex colour, or the resource's own value when Flutter has not
    /// written one yet.
    private fun color(hex: String?, fallback: Int): Int =
        if (hex.isNullOrBlank()) fallback
        else runCatching { Color.parseColor(hex) }.getOrDefault(fallback)
}
