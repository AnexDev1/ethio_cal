package com.softwareguy.zare

import android.content.ComponentName
import android.content.Context
import android.content.pm.PackageManager
import java.util.Calendar

/**
 * The launcher icon follows the day: sunrise, midday, evening. Android cannot
 * redraw an icon, so the manifest has one entry for each and only one is on.
 */
enum class AppIcon(private val from: Int) {
    Sunrise(5), Day(10), Evening(17);

    private fun name(c: Context) = ComponentName(c, "com.softwareguy.zare.Icon$name")

    companion object {
        /** True while the app is on screen. Launchers redraw when the icon changes, so that waits. */
        @Volatile var inUse = false

        fun at(hour: Int): AppIcon = entries.lastOrNull { hour >= it.from } ?: Evening

        fun update(c: Context) {
            if (inUse) return
            val want = if (Store.of(c).dynamicIcon) at(Calendar.getInstance().get(Calendar.HOUR_OF_DAY)) else Sunrise
            val pm = c.packageManager
            fun isOn(i: AppIcon) = when (pm.getComponentEnabledSetting(i.name(c))) {
                PackageManager.COMPONENT_ENABLED_STATE_ENABLED -> true
                PackageManager.COMPONENT_ENABLED_STATE_DEFAULT -> i == Sunrise
                else -> false
            }
            fun set(i: AppIcon, on: Boolean) = pm.setComponentEnabledSetting(i.name(c),
                if (on) PackageManager.COMPONENT_ENABLED_STATE_ENABLED else PackageManager.COMPONENT_ENABLED_STATE_DISABLED, PackageManager.DONT_KILL_APP)
            // The new one first, so that the app is never without an icon.
            if (!isOn(want)) set(want, true)
            entries.filter { it != want && isOn(it) }.forEach { set(it, false) }
        }

        /** When the icon next has to change. */
        fun nextChange(now: Long): Long = entries.minOf { i ->
            Calendar.getInstance().apply {
                timeInMillis = now
                set(Calendar.HOUR_OF_DAY, i.from); set(Calendar.MINUTE, 0); set(Calendar.SECOND, 1); set(Calendar.MILLISECOND, 0)
                if (timeInMillis <= now) add(Calendar.DAY_OF_MONTH, 1)
            }.timeInMillis
        }
    }
}
