package com.softwareguy.zare.widget

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import com.softwareguy.zare.AppIcon
import com.softwareguy.zare.Store
import com.softwareguy.zare.reminder.Reminders
import java.util.Calendar

/**
 * Keeps widgets current: a gentle redraw every 15 minutes while the phone is
 * awake, and one precise redraw at midnight when the date turns over.
 */
class Ticker : BroadcastReceiver() {
    override fun onReceive(c: Context, intent: Intent) {
        val pending = goAsync()
        Thread {
            try {
                BaseWidget.updateAll(c)
                BaseWidget.publishPreviews(c)
                Reminders.refreshStatusDate(c)
                AppIcon.update(c)
                // Alarms are dropped on reboot and on update, and move when the clock changes.
                when (intent.action) {
                    TICK -> {}
                    // Also shows anything that came due while the phone was off.
                    Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_MY_PACKAGE_REPLACED -> Reminders.fire(c)
                    else -> Reminders.schedule(c)
                }
                schedule(c)
            } finally { pending.finish() }
        }.start()
    }

    companion object {
        const val TICK = "zare.TICK"
        private const val QUARTER = 15 * 60_000L

        fun schedule(c: Context) {
            val am = c.getSystemService(AlarmManager::class.java)
            val store = Store.of(c)
            val quarter = pending(c, 1); val midnight = pending(c, 2)
            val now = System.currentTimeMillis()
            if (store.dynamicIcon) am.set(AlarmManager.RTC, AppIcon.nextChange(now), pending(c, 3)) else am.cancel(pending(c, 3))
            if (BaseWidget.placed(c).isEmpty() && !store.statusDate) { am.cancel(quarter); am.cancel(midnight); return }
            am.set(AlarmManager.RTC, (now / QUARTER + 1) * QUARTER + 500, quarter)
            val next = Calendar.getInstance(store.zone).apply {
                add(Calendar.DAY_OF_MONTH, 1); set(Calendar.HOUR_OF_DAY, 0); set(Calendar.MINUTE, 0); set(Calendar.SECOND, 1); set(Calendar.MILLISECOND, 0)
            }.timeInMillis
            exact(am, next, midnight, wake = false)
        }

        fun exact(am: AlarmManager, at: Long, pi: PendingIntent, wake: Boolean = true) {
            val type = if (wake) AlarmManager.RTC_WAKEUP else AlarmManager.RTC
            val allowed = android.os.Build.VERSION.SDK_INT < 31 || am.canScheduleExactAlarms()
            try { if (allowed) am.setExactAndAllowWhileIdle(type, at, pi) else am.setAndAllowWhileIdle(type, at, pi) }
            catch (_: SecurityException) { am.setAndAllowWhileIdle(type, at, pi) }
        }

        private fun pending(c: Context, code: Int) = PendingIntent.getBroadcast(
            c, code, Intent(c, Ticker::class.java).setAction(TICK), PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    }
}
