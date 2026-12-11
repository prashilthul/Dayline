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
import android.graphics.PointF
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Log
import android.view.View
import android.widget.RemoteViews
import androidx.core.content.ContextCompat
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin
import org.json.JSONArray
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow
import kotlin.math.sin
import kotlin.math.sqrt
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
        DaylineWidget.showQuote(context)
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

    /// One queue, so a second tap cannot interleave frames with the first.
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
        val paper = color(prefs.getString("widget_bg", null), R.color.widget_bg)
        val live = color(prefs.getString("widget_live", null), R.color.widget_live)

        views.setViewVisibility(R.id.widget_loading, View.GONE)
        if (text.isNullOrBlank()) {
            // Nothing read yet: the card is a drawn afternoon with the way in
            // under it, not a grey sentence in a grey box.
            val art = runCatching { emptyArt(artSize(context), accent, live, ink, paper) }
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
            views.setViewVisibility(R.id.widget_next_label, View.VISIBLE)
            views.setViewVisibility(R.id.widget_action_row, View.GONE)
            views.setViewPadding(R.id.widget_body, 0, 0, 0, 0)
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
            views.setViewVisibility(R.id.widget_next_label, View.GONE)
            val density = context.resources.displayMetrics.density
            val side = (14 * density).toInt()
            val top = (10 * density).toInt()
            views.setViewPadding(R.id.widget_body, side, top, side, top)
            views.setViewVisibility(R.id.widget_action_row, View.VISIBLE)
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
        val ink = ContextCompat.getColor(context, R.color.widget_live_ink)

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
        val density = context.resources.displayMetrics.density
        val options = ids(context).firstOrNull()?.let {
            AppWidgetManager.getInstance(context).getAppWidgetOptions(it)
        }
        val width = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH, 0)?.takeIf { it > 0 } ?: 320
        val height = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0)?.takeIf { it > 0 } ?: 110
        return ((width * density).toInt() to (height * density).toInt())
    }

    /// The empty card, drawn the way the onboarding scenes are: the lavender
    /// block, the day as a brush hill line, a paper sun with a loose ring
    /// round it, and the green dot where the line runs out.
    private fun emptyArt(
        size: Pair<Int, Int>,
        accent: Int,
        live: Int,
        ink: Int,
        paper: Int,
    ): Bitmap {
        val (w, h) = size
        val bitmap = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        canvas.drawRect(0f, 0f, w.toFloat(), h.toFloat(), Paint().apply { color = accent })
        brushStroke(
            canvas,
            points(-0.05f, 0.84f, 0.2f, 0.76f, 0.42f, 0.86f, 0.66f, 0.74f, 0.86f, 0.8f, 1.05f, 0.72f),
            0.05f, ink, 8, 1f,
        )
        canvas.drawCircle(0.64f * w, 0.36f * h, 0.07f * h, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = paper })
        brushStroke(canvas, ring(0.64f, 0.36f, 0.14f, w, h), 0.03f, ink, 12, 1f)
        canvas.drawCircle(0.9f * w, 0.78f * h, 0.03f * h, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = live })
        return bitmap
    }

    /// One frame of the day-line preloader: a single brush stroke drawing
    /// itself, with the green dot riding its tip.
    private fun dayLine(ink: Int, live: Int, t: Float): Bitmap {
        val w = 900
        val h = 132
        val bitmap = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        val tip = brushStroke(
            canvas,
            points(0.03f, 0.6f, 0.25f, 0.3f, 0.5f, 0.7f, 0.75f, 0.3f, 0.97f, 0.55f),
            0.14f, ink, 5, 0.03f + 0.94f * t,
        )
        if (tip != null) {
            canvas.drawCircle(tip.x, tip.y, h * 0.11f, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = live })
        }
        return bitmap
    }

    /// Draws the first [t] of a tapered brush stroke through [points], given
    /// as fractions of the canvas. It lands quickly, swells a little and lifts
    /// into a tail, which is what makes the line read as hand-made. Returns the
    /// brush tip, or null when nothing is drawn yet.
    private fun brushStroke(
        canvas: Canvas,
        points: List<PointF>,
        width: Float,
        color: Int,
        seed: Int,
        t: Float,
    ): PointF? {
        if (t <= 0f) return null
        val w = canvas.width.toFloat()
        val h = canvas.height.toFloat()
        val pts = sample(points).map { PointF(it.x * w, it.y * h) }
        val lengths = FloatArray(pts.size)
        for (i in 1 until pts.size) lengths[i] = lengths[i - 1] + distance(pts[i - 1], pts[i])
        val total = lengths.last()
        if (total == 0f) return null
        val visible = total * t
        val half = width * h / 2
        val left = ArrayList<PointF>()
        val right = ArrayList<PointF>()
        var head = pts[0]
        var headHalf = 0f
        for (i in pts.indices) {
            var p = pts[i]
            var s = lengths[i]
            if (s > visible) {
                val f = (visible - lengths[i - 1]) / (s - lengths[i - 1])
                p = PointF(
                    pts[i - 1].x + (p.x - pts[i - 1].x) * f,
                    pts[i - 1].y + (p.y - pts[i - 1].y) * f,
                )
                s = visible
            }
            val a = pts[max(0, i - 1)]
            val b = pts[min(pts.size - 1, i + 1)]
            val len = distance(a, b).takeIf { it > 0f } ?: 1f
            val nx = -(b.y - a.y) / len
            val ny = (b.x - a.x) / len
            val u = s / total
            val taper = min(1f, min(u / 0.08f, (1 - u) / 0.28f)).coerceIn(0.12f, 1f).toDouble().pow(0.75).toFloat()
            val wobble = 1 + 0.12f * sin(u * 11 + seed * 1.7f)
            val k = half * taper * wobble
            left.add(PointF(p.x + nx * k, p.y + ny * k))
            right.add(PointF(p.x - nx * k, p.y - ny * k))
            head = p
            headHalf = k
            if (s >= visible) break
        }
        val path = Path()
        path.moveTo(left[0].x, left[0].y)
        for (q in left.drop(1) + right.reversed()) path.lineTo(q.x, q.y)
        path.close()
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply { this.color = color }
        canvas.drawPath(path, paint)
        if (t < 1f) canvas.drawCircle(head.x, head.y, headHalf, paint)
        return head
    }

    /// Catmull-Rom through the authored points, so a few points make a smooth,
    /// slightly loose line.
    private fun sample(p: List<PointF>): List<PointF> {
        if (p.size < 3) {
            return (0..12).map { i ->
                val f = i / 12f
                PointF(p.first().x + (p.last().x - p.first().x) * f, p.first().y + (p.last().y - p.first().y) * f)
            }
        }
        val out = ArrayList<PointF>()
        for (i in 0 until p.size - 1) {
            val p0 = p[max(0, i - 1)]
            val p1 = p[i]
            val p2 = p[i + 1]
            val p3 = p[min(p.size - 1, i + 2)]
            for (j in 0 until 14) {
                val t = j / 14f
                val t2 = t * t
                val t3 = t2 * t
                fun axis(a0: Float, a1: Float, a2: Float, a3: Float) =
                    (a1 * 2 + (a2 - a0) * t + (a0 * 2 - a1 * 5 + a2 * 4 - a3) * t2 + (a1 * 3 - a0 - a2 * 3 + a3) * t3) * 0.5f
                out.add(PointF(axis(p0.x, p1.x, p2.x, p3.x), axis(p0.y, p1.y, p2.y, p3.y)))
            }
        }
        out.add(p.last())
        return out
    }

    /// A loop that is not quite round and not quite closed, the way a brush
    /// comes back past where it started. Points are in canvas fractions.
    private fun ring(cx: Float, cy: Float, r: Float, w: Int, h: Int): List<PointF> {
        val rand = Random(3)
        return (0..18).map { i ->
            val a = -0.4 + 6.9 * i / 18
            val rr = r * (1 + (rand.nextFloat() - 0.5f) * 0.08f)
            PointF(cx + rr * h / w * cos(a).toFloat(), cy + rr * sin(a).toFloat())
        }
    }

    private fun points(vararg xy: Float): List<PointF> =
        xy.toList().chunked(2).map { PointF(it[0], it[1]) }

    private fun distance(a: PointF, b: PointF): Float {
        val dx = b.x - a.x
        val dy = b.y - a.y
        return sqrt(dx * dx + dy * dy)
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
