package com.softwareguy.zare.reminder

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.drawable.Icon
import android.os.Build
import com.softwareguy.zare.Event
import com.softwareguy.zare.R
import com.softwareguy.zare.Store
import com.softwareguy.zare.calendar.EthDate
import com.softwareguy.zare.calendar.EthTime
import com.softwareguy.zare.calendar.GregDate
import com.softwareguy.zare.calendar.Moment
import com.softwareguy.zare.calendar.toGeez
import com.softwareguy.zare.widget.BaseWidget
import com.softwareguy.zare.widget.Fonts
import com.softwareguy.zare.widget.Ticker
import java.util.Calendar

/** Event reminders and the optional Ethiopian date in the status bar. */
object Reminders {
    private const val EVENTS = "events"
    private const val STATUS = "date"
    private const val STATUS_ID = 13
    const val FIRE = "zare.FIRE"
    /** All-day events remind at 08:00, two o'clock in the Ethiopian morning. */
    private const val ALL_DAY_MINUTES = 8 * 60

    private class Due(val event: Event, val jdn: Int, val at: Long)

    private fun dueAt(e: Event, jdn: Int): Long {
        val g = GregDate.fromJdn(jdn); val m = e.minutes ?: ALL_DAY_MINUTES
        return Calendar.getInstance().apply {
            clear(); set(g.year, g.month - 1, g.day, m / 60, m % 60)
        }.timeInMillis - (e.remind ?: 0) * 60_000L
    }

    /** The first reminder strictly after [after]. */
    private fun nextDue(e: Event, after: Long): Due? {
        if (e.remind == null) return null
        var from = Moment(after).jdn
        repeat(4) {
            val j = e.nextOn(from) ?: return null
            val at = dueAt(e, j)
            if (at > after) return Due(e, j, at)
            from = j + 1
        }
        return null
    }

    fun schedule(c: Context, after: Long = System.currentTimeMillis()) {
        val am = c.getSystemService(AlarmManager::class.java)
        val store = Store.of(c)
        val next = store.events.mapNotNull { nextDue(it, after) }.minByOrNull { it.at }
        val pi = PendingIntent.getBroadcast(c, 3, Intent(c, ReminderReceiver::class.java).setAction(FIRE),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        store.mark("due", next?.at?.toString() ?: "")
        if (next == null) am.cancel(pi) else Ticker.exact(am, next.at, pi)
    }

    /** Posts everything that came due since the alarm was set, then arms the next one. */
    fun fire(c: Context) {
        val store = Store.of(c); val now = System.currentTimeMillis()
        val since = store.marked("due")?.toLongOrNull()
        if (since != null) for (e in store.events) nextDue(e, since - 1)?.takeIf { it.at <= now }?.let { post(c, store, it) }
        schedule(c, now)
    }

    private fun channel(c: Context, id: String, name: String, importance: Int) {
        if (Build.VERSION.SDK_INT >= 26) manager(c).createNotificationChannel(NotificationChannel(id, name, importance).apply {
            setShowBadge(id == EVENTS)
            if (id == STATUS) { setSound(null, null); enableVibration(false) }
        })
    }

    private fun manager(c: Context) = c.getSystemService(NotificationManager::class.java)
    private fun builder(c: Context, channel: String) =
        if (Build.VERSION.SDK_INT >= 26) Notification.Builder(c, channel) else @Suppress("DEPRECATION") Notification.Builder(c)

    private fun post(c: Context, store: Store, due: Due) {
        channel(c, EVENTS, store.data.ui("reminder", store.lang), NotificationManager.IMPORTANCE_HIGH)
        val d = EthDate.fromJdn(due.jdn); val lang = store.lang
        val time = due.event.minutes?.let { val t = EthTime(it); "  ·  ${t.label} ${store.data.periods(lang)[t.period]}" } ?: ""
        val n = builder(c, EVENTS).setSmallIcon(R.drawable.ic_notification).setColor(due.event.color)
            .setContentTitle(due.event.title)
            .setContentText("${store.data.weekdays(lang)[d.weekday - 1]}, ${store.data.months(lang)[d.month - 1]} ${d.day}$time")
            .setContentIntent(BaseWidget.open(c, "events", 9000)).setAutoCancel(true)
            .setCategory(Notification.CATEGORY_EVENT).setShowWhen(true).build()
        manager(c).notify(due.event.id.hashCode(), n)
    }

    /** A silent ongoing notification whose icon is today's Ethiopian day number. */
    fun refreshStatusDate(c: Context) {
        val store = Store.of(c); val nm = manager(c)
        if (!store.statusDate) { nm.cancel(STATUS_ID); return }
        // Android hides the icons of low importance channels, so this one is normal but mute.
        channel(c, STATUS, store.data.ui("today", store.lang), NotificationManager.IMPORTANCE_DEFAULT)
        val now = Moment(System.currentTimeMillis(), store.zone); val e = now.eth; val lang = store.lang
        val label = if (store.geez) toGeez(e.day) else "${e.day}"
        val size = 96; val bmp = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        val p = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.WHITE; typeface = Fonts.sans(c, 800); textSize = 92f; textAlign = Paint.Align.CENTER }
        p.measureText(label).let { if (it > size) p.textSize *= size / it }
        val b = android.graphics.Rect().also { p.getTextBounds(label, 0, label.length, it) }
        Canvas(bmp).drawText(label, size / 2f, size / 2f - b.exactCenterY(), p)
        val hol = store.almanac.on(now.jdn).firstOrNull()?.name(lang) ?: store.almanac.fastOn(now.jdn)?.let { store.data.fast(it.id, lang) }
        val n = builder(c, STATUS).setSmallIcon(Icon.createWithBitmap(bmp))
            .setColor(Color.parseColor(store.data.monthColors[e.month - 1]))
            .setContentTitle("${store.data.weekdays(lang)[e.weekday - 1]}, ${store.data.months(lang)[e.month - 1]} $label")
            .setContentText(listOfNotNull("${store.data.gregorianMonths(lang)[now.greg.month - 1]} ${now.greg.day}, ${now.greg.year}", hol).joinToString("  ·  "))
            .setContentIntent(BaseWidget.open(c, "today", 9001)).setOngoing(true).setOnlyAlertOnce(true).setShowWhen(false).build()
        nm.notify(STATUS_ID, n)
    }
}

class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(c: Context, i: Intent) = Reminders.fire(c)
}
