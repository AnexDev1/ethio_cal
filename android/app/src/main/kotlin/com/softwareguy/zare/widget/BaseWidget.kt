package com.softwareguy.zare.widget

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.appwidget.AppWidgetProviderInfo
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.util.SizeF
import android.util.TypedValue
import android.widget.RemoteViews
import com.softwareguy.zare.MainActivity
import com.softwareguy.zare.R
import com.softwareguy.zare.Store
import com.softwareguy.zare.calendar.Moment
import kotlin.math.abs
import kotlin.math.min
import kotlin.math.sqrt

/**
 * All widgets share this provider. Dates are worked out here, natively, so a
 * widget stays right even if the app is never opened again.
 */
abstract class BaseWidget : AppWidgetProvider() {
    override fun onUpdate(c: Context, m: AppWidgetManager, ids: IntArray) {
        val store = Store.of(c); val entry = Entry.of(javaClass)
        for (id in ids) {
            if (store.style(id) == null) store.claimPending(javaClass.simpleName)?.let { store.saveStyle(id, it) }
            draw(c, m, id, entry, store)
        }
        Ticker.schedule(c)
    }

    override fun onAppWidgetOptionsChanged(c: Context, m: AppWidgetManager, id: Int, options: Bundle) =
        draw(c, m, id, Entry.of(javaClass), Store.of(c))

    override fun onDeleted(c: Context, ids: IntArray) { val s = Store.of(c); ids.forEach(s::removeStyle) }

    /** Restored from a backup or a new phone: the ids change, the styles move with them. */
    override fun onRestored(c: Context, old: IntArray, new: IntArray) {
        val s = Store.of(c); val styles = old.map { s.style(it) }
        old.forEach(s::removeStyle)
        new.forEachIndexed { i, id -> styles.getOrNull(i)?.let { s.saveStyle(id, it) } }
    }

    companion object {
        fun draw(c: Context, m: AppWidgetManager, id: Int, entry: Entry, store: Store) {
            val style = Style.parse(store.style(id), entry.defaultStyle)
            val o = m.getAppWidgetOptions(id)
            fun dp(key: String, fallback: Int) = o.getInt(key).let { if (it > 0) it else fallback }.toFloat()
            val minW = dp(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, entry.kind.w); val maxW = dp(AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH, entry.kind.w)
            val minH = dp(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, entry.kind.h); val maxH = dp(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, entry.kind.h)
            val views = if (Build.VERSION.SDK_INT >= 31) {
                @Suppress("DEPRECATION")
                val sizes = o.getParcelableArrayList<SizeF>(AppWidgetManager.OPTION_APPWIDGET_SIZES)
                    ?.filter { it.width > 0 && it.height > 0 }?.distinct()?.take(4)?.ifEmpty { null }
                    ?: listOf(SizeF(minW, maxH), SizeF(maxW, minH)).distinct()
                RemoteViews(sizes.associateWith { build(c, entry, style, store, it.width, it.height, sizes.size, id) })
            } else if (minW == maxW && minH == maxH) build(c, entry, style, store, minW, minH, 1, id)
            else RemoteViews(build(c, entry, style, store, maxW, minH, 2, id), build(c, entry, style, store, minW, maxH, 2, id))
            m.updateAppWidget(id, views)
        }

        fun build(c: Context, entry: Entry, style: Style, store: Store, wDp: Float, hDp: Float, variants: Int, id: Int, maxScale: Float = 4f): RemoteViews {
            val dm = c.resources.displayMetrics
            // The system caps the bitmaps in one widget at 1.5 screens; share out one screen.
            val budget = dm.widthPixels.toFloat() * dm.heightPixels / variants
            val scale = min(min(dm.density, maxScale), sqrt(budget / (wDp * hDp)))
            val renderer = Renderer(c, store, entry.kind, style, wDp, hDp, scale)
            val clock = entry.kind == Kind.CLOCK
            return RemoteViews(c.packageName, if (clock) R.layout.widget_clock else R.layout.widget_image).apply {
                setImageViewBitmap(R.id.image, renderer.render())
                setContentDescription(R.id.image, renderer.describe())
                setOnClickPendingIntent(android.R.id.background, open(c, entry.kind.route, id))
                if (clock) {
                    setTextViewTextSize(R.id.clock, TypedValue.COMPLEX_UNIT_PX, renderer.clockTextPx() / scale * dm.density)
                    setTextColor(R.id.clock, renderer.foreground)
                    setString(R.id.clock, "setTimeZone", ethiopianClockZone(store))
                }
            }
        }

        /** Ethiopian time runs six hours behind the wall clock, so TextClock can tick it live. */
        private fun ethiopianClockZone(store: Store): String {
            val minutes = store.zone.getOffset(System.currentTimeMillis()) / 60000 - 360
            return "GMT%s%02d:%02d".format(java.util.Locale.ROOT, if (minutes < 0) "-" else "+", abs(minutes) / 60, abs(minutes) % 60)
        }

        fun open(c: Context, route: String, code: Int): PendingIntent = PendingIntent.getActivity(
            c, code, Intent(c, MainActivity::class.java).setAction("open.$route").putExtra("route", route)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        fun placed(c: Context): List<Pair<Entry, Int>> {
            val m = AppWidgetManager.getInstance(c)
            return Entry.entries.flatMap { e -> m.getAppWidgetIds(ComponentName(c, e.cls)).map { e to it } }
        }

        /**
         * Android 15 and later can show a live picture in the widget picker, so
         * it gets today's date in the reader's own language. Older versions use
         * the images in drawable-nodpi. The system limits how often this may be
         * called, so it runs only when something visible has changed.
         */
        fun publishPreviews(c: Context) {
            if (Build.VERSION.SDK_INT < 35) return
            val store = Store.of(c); val now = Moment(System.currentTimeMillis(), store.zone)
            val stamp = "${now.jdn}/${store.lang}/${store.geez}/${store.weekStart}"
            if (store.marked("previews") == stamp) return
            store.withSampleEvent(now.jdn)
            val m = AppWidgetManager.getInstance(c)
            val cells = m.getInstalledProvidersForPackage(c.packageName, null).associate { it.provider.className to (it.targetCellWidth to it.targetCellHeight) }
            val done = Entry.entries.count { e ->
                try {
                    // Launchers fit the picture to the widget's cells, so draw it in that shape.
                    val (cols, rows) = cells[e.cls.name] ?: (2 to 2)
                    val v = build(c, e, e.defaultStyle, store, cols * 88f, rows * 98f, 1, 0, maxScale = 2f)
                    m.setWidgetPreview(ComponentName(c, e.cls), AppWidgetProviderInfo.WIDGET_CATEGORY_HOME_SCREEN, v)
                } catch (x: Exception) { android.util.Log.w("Widgets", "preview $e", x); false }
            }
            if (done == Entry.entries.size) store.mark("previews", stamp)
        }

        fun updateAll(c: Context) {
            val m = AppWidgetManager.getInstance(c); val store = Store.of(c)
            for ((entry, id) in placed(c)) try { draw(c, m, id, entry, store) } catch (e: Exception) { android.util.Log.e("Widgets", "draw $entry", e) }
        }
    }
}

class TodayWidget : BaseWidget()
class MonthWidget : BaseWidget()
class ClockWidget : BaseWidget()
class HolidayWidget : BaseWidget()
class YearDotsWidget : BaseWidget()
class DualWidget : BaseWidget()
class FastingWidget : BaseWidget()
class AgendaWidget : BaseWidget()
class EventWidget : BaseWidget()
class GeezWidget : BaseWidget()
