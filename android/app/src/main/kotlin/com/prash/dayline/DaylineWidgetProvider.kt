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
import android.util.Log
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin
import org.json.JSONArray
import kotlin.random.Random

/// 5x2 reading surface on the launcher.
///
/// The quote and the palette are written by Flutter through home_widget's
/// preference bridge, so the widget keeps the app's own theme and never needs
/// to wake the engine to redraw. Tapping the card opens the app; the one
/// labelled action walks the cached pool without opening it.
class DaylineWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        // Launchers never report when a widget page becomes visible, so every
        // update is treated as an arrival: add, boot, and the refresh the app
        // sends when it goes to the background.
        DaylineWidget.reveal(context)
    }
}

/// The next action lives outside the Flutter engine on purpose: a tap should
/// not wait for the app to start.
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
    private const val TAG = "DaylineWidget"
    const val ACTION_NEXT = "com.prash.dayline.action.WIDGET_NEXT"

    private const val FRAMES = 9
    private const val FRAME_MS = 42L
    private const val REVEAL_FRAMES = 12
    private const val REVEAL_MS = 34L

    /// One queue for both animations, so `next` and the arrival reveal cannot
    /// interleave frames.
    private val main = Handler(Looper.getMainLooper())
    private var pendingFinish: (() -> Unit)? = null

    fun ids(context: Context): IntArray =
        AppWidgetManager.getInstance(context)
            .getAppWidgetIds(ComponentName(context, DaylineWidgetProvider::class.java))

    /// The settled state: quote, author, action.
    fun showQuote(context: Context) {
        push(context, quoteViews(context, HomeWidgetPlugin.getData(context)))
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
        cancel()
        pendingFinish = done
        if (ids(context).isEmpty()) return finish()
        val prefs = HomeWidgetPlugin.getData(context)
        var frame = 0
        val step = object : Runnable {
            override fun run() {
                if (frame > FRAMES) {
                    showQuote(context)
                    finish()
                    return
                }
                push(context, loading(context, prefs, frame / FRAMES.toFloat()))
                frame++
                main.postDelayed(this, FRAME_MS)
            }
        }
        step.run()
    }

    /// The arrival reveal: a lavender plate with a green edge lifts off the
    /// card. Played on any update, with a delay when the app is leaving the
    /// foreground so the home animation has finished first.
    fun reveal(context: Context, delayMs: Long = 0) {
        cancel()
        if (ids(context).isEmpty()) return
        val prefs = HomeWidgetPlugin.getData(context)
        val accent = color(prefs.getString("widget_accent", null), R.color.widget_accent)
        val live = color(prefs.getString("widget_live", null), R.color.widget_live)
        for (i in 0..REVEAL_FRAMES) {
            main.postDelayed({
                val views = quoteViews(context, prefs)
                if (i == REVEAL_FRAMES) {
                    views.setViewVisibility(R.id.widget_reveal, View.GONE)
                } else {
                    val t = i / REVEAL_FRAMES.toFloat()
                    val eased = 1f - (1f - t) * (1f - t) * (1f - t)
                    views.setViewVisibility(R.id.widget_reveal, View.VISIBLE)
                    views.setImageViewBitmap(
                        R.id.widget_reveal,
                        curtain(accent, live, eased),
                    )
                }
                push(context, views)
            }, delayMs + i * REVEAL_MS)
        }
    }

    private fun cancel() {
        main.removeCallbacksAndMessages(null)
        val finish = pendingFinish
        pendingFinish = null
        finish?.invoke()
    }

    private fun finish() {
        val finish = pendingFinish
        pendingFinish = null
        finish?.invoke()
    }

    private fun quoteViews(context: Context, prefs: SharedPreferences): RemoteViews {
        val views = chrome(context, prefs)
        val text = prefs.getString("quote_text", null)
        // A launcher draws nothing for a broken view, so every apply, layout
        // and draw of this widget is guarded. A failure paints one log line
        // and a plain card instead of RemoteViewsException in the picker.
        val author = prefs.getString("quote_author", null)
        val showAuthor = prefs.getBoolean("quote_author_visible", true)
        val ink = color(prefs.getString("widget_ink", null), R.color.widget_ink)
        val dim = color(prefs.getString("widget_dim", null), R.color.widget_ink_dim)
        val accent = color(prefs.getString("widget_accent", null), R.color.widget_accent)
        val live = color(prefs.getString("widget_live", null), R.color.widget_live)

        views.setViewVisibility(R.id.widget_loading, View.GONE)
        if (text.isNullOrBlank()) {
            // Nothing read yet: the card is a drawn afternoon with the way in
            // under it, not a grey sentence in a grey box.
            val art = runCatching { emptyArt(artSize(context), accent, live, ink, dim) }
                .onFailure { Log.w(TAG, "empty art fell back to the text", it) }
                .getOrNull()
            Log.d(TAG, "empty state, art=${art != null}")
            if (art != null) {
                views.setImageViewBitmap(R.id.widget_art, art)
                views.setViewVisibility(R.id.widget_art, View.VISIBLE)
                views.setViewVisibility(R.id.widget_quote, View.GONE)
            } else {
                views.setTextViewText(
                    R.id.widget_quote,
                    context.getString(R.string.widget_placeholder),
                )
                views.setTextColor(R.id.widget_quote, dim)
                views.setViewVisibility(R.id.widget_quote, View.VISIBLE)
                views.setViewVisibility(R.id.widget_art, View.GONE)
            }
            views.setViewVisibility(R.id.widget_author, View.GONE)
            views.setTextViewText(
                R.id.widget_next_label,
                context.getString(R.string.widget_open_label),
            )
            views.setViewVisibility(R.id.widget_next, View.VISIBLE)
            // With nothing to turn to, the one button is the way in, and a
            // refresh glyph would promise the wrong thing.
            views.setViewVisibility(R.id.widget_next_icon, View.GONE)
            views.setOnClickPendingIntent(
                R.id.widget_next,
                HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java),
            )
        } else {
            views.setViewVisibility(R.id.widget_art, View.GONE)
            views.setViewVisibility(R.id.widget_quote, View.VISIBLE)
            views.setTextViewText(
                R.id.widget_next_label,
                context.getString(R.string.widget_next_label),
            )
            views.setViewVisibility(R.id.widget_next, View.VISIBLE)
            views.setViewVisibility(R.id.widget_next_icon, View.VISIBLE)
            views.setTextViewText(R.id.widget_quote, text)
            views.setTextColor(R.id.widget_quote, ink)
            if (showAuthor && !author.isNullOrBlank()) {
                views.setTextViewText(R.id.widget_author, "— $author")
                views.setViewVisibility(R.id.widget_author, View.VISIBLE)
            } else {
                views.setViewVisibility(R.id.widget_author, View.GONE)
            }
        }
        return views
    }

    private fun loading(context: Context, prefs: SharedPreferences, t: Float): RemoteViews {
        val views = chrome(context, prefs)
        val ink = color(prefs.getString("widget_ink", null), R.color.widget_ink)
        val live = color(prefs.getString("widget_live", null), R.color.widget_live)
        views.setViewVisibility(R.id.widget_art, View.GONE)
        views.setViewVisibility(R.id.widget_quote, View.INVISIBLE)
        views.setViewVisibility(R.id.widget_author, View.GONE)
        // The action is already running, so it steps out of the way.
        views.setViewVisibility(R.id.widget_next, View.INVISIBLE)
        views.setViewVisibility(R.id.widget_loading, View.VISIBLE)
        views.setImageViewBitmap(R.id.widget_loading, dayLine(ink, live, t))
        return views
    }

    /// Background, tinted action and the two tap targets.
    private fun chrome(context: Context, prefs: SharedPreferences): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.dayline_widget)
        val bg = color(prefs.getString("widget_bg", null), R.color.widget_bg)
        val ink = color(prefs.getString("widget_ink", null), R.color.widget_ink)

        // RemoteViews cannot carry a rounded drawable, and launchers round the
        // widget corners themselves, so a flat colour is the right shape.
        views.setInt(R.id.widget_root, "setBackgroundColor", bg)
        views.setOnClickPendingIntent(
            R.id.widget_root,
            HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java),
        )
        views.setOnClickPendingIntent(R.id.widget_next, nextIntent(context))

        val icon = (14 * context.resources.displayMetrics.density).toInt()
        views.setImageViewBitmap(
            R.id.widget_next_icon,
            tinted(context, R.drawable.ic_widget_next, ink, icon),
        )
        views.setTextColor(R.id.widget_next_label, ink)
        views.setViewVisibility(
            R.id.widget_next,
            if (pool(prefs).length() > 1) View.VISIBLE else View.INVISIBLE,
        )
        views.setViewVisibility(R.id.widget_reveal, View.GONE)
        return views
    }

    /// One bad view must not take the whole card down with it: the launcher
    /// reports a failed update to the reader as a broken widget.
    private fun push(context: Context, views: RemoteViews) {
        val manager = AppWidgetManager.getInstance(context)
        for (id in ids(context)) {
            runCatching { manager.updateAppWidget(id, views) }
                .onFailure { Log.w(TAG, "update rejected for widget $id", it) }
        }
    }

    private fun nextIntent(context: Context): PendingIntent {
        val intent = Intent(context, WidgetActionReceiver::class.java).setAction(ACTION_NEXT)
        var flags = PendingIntent.FLAG_UPDATE_CURRENT
        if (Build.VERSION.SDK_INT >= 23) flags = flags or PendingIntent.FLAG_IMMUTABLE
        return PendingIntent.getBroadcast(context, 7, intent, flags)
    }

    /// The canvas the art is drawn on: the card's width, and what is left of
    /// its height above the action. Only the aspect ratio has to be right,
    /// since the image is fitted into the quote's own frame.
    private fun artSize(context: Context): Pair<Int, Int> {
        val metrics = context.resources.displayMetrics
        val width = metrics.widthPixels - (28 * metrics.density).toInt()
        val height = (metrics.heightPixels * 0.12f).toInt()
        return (width to height)
    }

    /// The empty card: a lavender dome anchored low in the sky, two rings
    /// beside it, and the horizon running under both. Composed in fractions of
    /// its own canvas, so it settles at any widget size.
    private fun emptyArt(
        size: Pair<Int, Int>,
        accent: Int,
        live: Int,
        ink: Int,
        dim: Int,
    ): Bitmap {
        val (w, h) = size
        val bitmap = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        // Transparent, so the card's own paper, corners and palette show
        // through and the drawing cannot go opaque over them.
        val canvas = Canvas(bitmap)

        val fill = Paint(Paint.ANTI_ALIAS_FLAG).apply { style = Paint.Style.FILL }

        // The dome. Wide and low, so it reads as evening rather than as an
        // icon, and clear of the action along the bottom.
        val domeR = h * 0.46f
        val domeX = w * 0.26f
        val domeY = h * 0.66f
        fill.color = accent
        canvas.drawArc(
            domeX - domeR, domeY - domeR, domeX + domeR, domeY + domeR,
            180f, 180f, true, fill,
        )

        // Two rings on the right, one alive and one not, at the height where
        // the eye lands first.
        val stroke = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeCap = Paint.Cap.ROUND
        }
        val cx = w * 0.74f
        val cy = h * 0.42f
        stroke.color = dim
        stroke.strokeWidth = h * 0.010f
        canvas.drawCircle(cx, cy, h * 0.21f, stroke)
        stroke.color = live
        stroke.strokeWidth = h * 0.014f
        canvas.drawCircle(cx, cy, h * 0.115f, stroke)

        // The horizon, and the moment it reaches.
        stroke.color = ink
        stroke.strokeWidth = h * 0.010f
        canvas.drawLine(w * 0.10f, domeY, w * 0.90f, domeY, stroke)
        fill.color = live
        canvas.drawCircle(w * 0.90f, domeY, h * 0.030f, fill)
        return bitmap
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

    /// One frame of the arrival reveal. The image is stretched to the widget,
    /// so a two-pixel column is enough: the accent area covers the top, the
    /// green row marks the moving edge, and everything below is transparent.
    private fun curtain(accent: Int, live: Int, t: Float): Bitmap {
        val h = 120
        val bitmap = Bitmap.createBitmap(2, h, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        val edge = (h * (1f - t)).toInt().coerceIn(0, h)
        if (edge > 0) {
            canvas.drawRect(0f, 0f, 2f, edge.toFloat(), Paint().apply { color = accent })
        }
        if (edge in 1 until h) {
            canvas.drawRect(0f, edge.toFloat(), 2f, (edge + 1).toFloat(), Paint().apply { color = live })
        }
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
