package com.softwareguy.zare

import android.content.Context
import com.softwareguy.zare.calendar.Almanac
import com.softwareguy.zare.calendar.CalendarData
import com.softwareguy.zare.calendar.EthDate
import org.json.JSONArray
import org.json.JSONObject
import java.util.TimeZone

/** One event written in the app. Dates are Ethiopian; [minutes] is null for all-day. */
class Event(j: JSONObject) {
    val id: String = j.getString("id")
    val title: String = j.optString("title")
    val date = EthDate(j.getInt("y"), j.getInt("m"), j.getInt("d"))
    val minutes: Int? = if (j.isNull("time")) null else j.getInt("time")
    val repeat: String = j.optString("repeat", "none")
    val remind: Int? = if (j.isNull("remind")) null else j.getInt("remind")
    val color: Int = j.optLong("color", 0xFF1F8565L).toInt()
    val pinned: Boolean = j.optBoolean("pinned")

    /** First occurrence on or after [from], or null when it is over. */
    fun nextOn(from: Int): Int? {
        val start = date.jdn
        if (start >= from) return start
        return when (repeat) {
            "daily" -> from
            "weekly" -> from + Math.floorMod(start - from, 7)
            "monthly" -> {
                var d = EthDate.fromJdn(from)
                // Pagume is short, so later days of the month skip it.
                repeat(3) {
                    if (date.day <= EthDate.daysInMonth(d.year, d.month)) {
                        val j = EthDate(d.year, d.month, date.day).jdn
                        if (j >= from) return j
                    }
                    d = if (d.month == 13) EthDate(d.year + 1, 1, 1) else EthDate(d.year, d.month + 1, 1)
                }
                null
            }
            "yearly" -> {
                val y = EthDate.fromJdn(from).year
                (y..y + 1).map { EthDate(it, date.month, minOf(date.day, EthDate.daysInMonth(it, date.month))).jdn }
                    .firstOrNull { it >= from }
            }
            else -> null
        }
    }
}

/** Settings and events synced from the app, plus the style of each placed widget. */
class Store private constructor(private val context: Context) {
    private val prefs = context.getSharedPreferences("native_state", Context.MODE_PRIVATE)
    private val state: JSONObject get() = try { JSONObject(prefs.getString("state", "{}")!!) } catch (_: Exception) { JSONObject() }
    private val s = state

    val lang: String = s.optString("lang", "am")
    val geez: Boolean = s.optBoolean("geez", false)
    val weekStart: Int = s.optInt("weekStart", 7)
    val statusDate: Boolean = s.optBoolean("statusDate", false)
    val dynamicIcon: Boolean = s.optBoolean("dynamicIcon", true)
    val zone: TimeZone = if (s.optString("zone") == "addis") TimeZone.getTimeZone("Africa/Addis_Ababa") else TimeZone.getDefault()
    /** Replaced only by [withSampleEvent], for pictures of widgets. */
    var events: List<Event> = (s.optJSONArray("events") ?: JSONArray()).let { a ->
        (0 until a.length()).mapNotNull { try { Event(a.getJSONObject(it)) } catch (_: Exception) { null } }
    }
    val data: CalendarData get() = calendar(context)
    val almanac: Almanac by lazy {
        val l = s.optJSONArray("layers")
        val layers = if (l == null) setOf("national", "orthodox", "islamic", "cultural") else (0 until l.length()).map { l.getString(it) }.toSet()
        Almanac(data, layers, s.optInt("hijriAdjust", 0))
    }

    /** Something to show in the widget picker before there are any events. */
    fun withSampleEvent(today: Int): Store = apply {
        if (events.isNotEmpty()) return@apply
        val e = EthDate.fromJdn(today + 12)
        events = listOf(Event(JSONObject(mapOf("id" to "sample", "title" to data.ui("sampleEvent", lang), "y" to e.year, "m" to e.month, "d" to e.day, "color" to 0xFFB3261EL, "pinned" to true))))
    }

    fun saveState(json: String) = prefs.edit().putString("state", json).commit()

    fun style(widgetId: Int): String? = prefs.getString("style_$widgetId", null)
    fun saveStyle(widgetId: Int, json: String) = prefs.edit().putString("style_$widgetId", json).commit()
    fun removeStyle(widgetId: Int) = prefs.edit().remove("style_$widgetId").apply()

    /** The style chosen in the app is claimed by the next widget of that kind. */
    fun setPending(provider: String, json: String) =
        prefs.edit().putString("pending_$provider", json).putLong("pending_at_$provider", System.currentTimeMillis()).commit()

    fun claimPending(provider: String): String? {
        val json = prefs.getString("pending_$provider", null) ?: return null
        val fresh = System.currentTimeMillis() - prefs.getLong("pending_at_$provider", 0) < 5 * 60_000
        prefs.edit().remove("pending_$provider").remove("pending_at_$provider").commit()
        return if (fresh) json else null
    }


    fun mark(key: String, value: String) = prefs.edit().putString("mark_$key", value).apply()
    fun marked(key: String): String? = prefs.getString("mark_$key", null)

    companion object {
        @Volatile private var cached: CalendarData? = null
        fun calendar(context: Context): CalendarData = cached ?: synchronized(this) {
            cached ?: CalendarData(
                context.assets.open("flutter_assets/assets/data/calendar.json").bufferedReader().use { it.readText() }
            ).also { cached = it }
        }

        /** Reads a fresh snapshot of the saved state. */
        fun of(context: Context) = Store(context.applicationContext ?: context)
    }
}
