package com.softwareguy.zare.calendar

import org.json.JSONArray
import org.json.JSONObject

class Holiday(val id: String, val category: String, val isPublic: Boolean, val jdn: Int, private val names: JSONObject) {
    fun name(lang: String) = names.text(lang)
}

class Fast(val id: String, val day: Int, val total: Int)
class FastSeason(val id: String, val start: Int, val end: Int)

fun JSONObject.text(lang: String): String {
    fun get(k: String) = if (isNull(k)) null else optString(k).ifEmpty { null }
    return get(lang) ?: (if (lang == "ti") get("am") else null) ?: get("en") ?: ""
}

private fun JSONArray.strings() = List(length()) { getString(it) }

/** Names and tables from assets/data/calendar.json, shared with the Flutter app. */
class CalendarData(source: String) {
    private val j = JSONObject(source)
    private fun list(key: String, lang: String) = j.getJSONObject(key).getJSONArray(lang).strings()

    fun months(lang: String) = list("months", lang)
    fun gregorianMonths(lang: String) = list("gregorianMonths", lang)
    fun weekdays(lang: String) = list("weekdays", lang)
    fun weekdaysShort(lang: String) = list("weekdaysShort", lang)
    fun periods(lang: String) = list("periods", lang)
    fun saint(day: Int, lang: String) = j.getJSONArray("saints").getJSONObject(day - 1).text(lang)
    fun fast(id: String, lang: String) = j.getJSONObject("fasts").getJSONObject(id).text(lang)
    fun ui(key: String, lang: String) = j.getJSONObject("ui").getJSONObject(key).text(lang)

    val monthColors: List<String> = j.getJSONArray("monthColors").strings()
    val tibeb: List<List<String>> = j.getJSONArray("tibeb").let { a -> List(a.length()) { a.getJSONArray(it).strings() } }
    val holidays: List<JSONObject> = j.getJSONArray("holidays").let { a -> List(a.length()) { a.getJSONObject(it) } }

    private val hijri = j.getJSONObject("hijriTable")
    val hijriFirstYear: Int = hijri.getInt("firstYear")
    val hijriStarts: IntArray = hijri.getJSONArray("masks").let { masks ->
        val out = IntArray(masks.length() * 12 + 1)
        out[0] = hijri.getInt("startJdn")
        for (i in 0 until masks.length() * 12) out[i + 1] = out[i] + 29 + (masks.getInt(i / 12) shr (i % 12) and 1)
        out
    }
}

fun easterJdn(ethYear: Int): Int {
    val y = ethYear + 8
    val a = y % 4; val b = y % 7; val c = y % 19
    val d = (19 * c + 15) % 30
    val e = Math.floorMod(2 * a + 4 * b - d + 34, 7)
    val month = (d + e + 114) / 31; val day = (d + e + 114) % 31 + 1
    val aa = (14 - month) / 12; val yy = y + 4800 - aa; val mm = month + 12 * aa - 3
    return day + (153 * mm + 2) / 5 + 365 * yy + yy / 4 - 32083
}

fun gennaDay(year: Int) = if (year % 4 == 0) 28 else 29

/** Mirrors lib/core/calendar/almanac.dart. Both are checked against test/fixtures. */
class Almanac(val data: CalendarData, private val layers: Set<String>, private val hijriAdjust: Int = 0) {
    private val cache = HashMap<Int, List<Holiday>>()

    /** Index of the Hijri month containing [jdn], or -1 when outside the table. */
    private fun hijriIndex(jdn: Int): Int {
        val s = data.hijriStarts; val j = jdn - hijriAdjust
        if (j < s.first() || j >= s.last()) return -1
        val i = s.binarySearch(j)
        return if (i >= 0) i else -i - 2
    }

    private fun hijriJdn(year: Int, month: Int, day: Int): Int? {
        val i = (year - data.hijriFirstYear) * 12 + month - 1
        return if (i < 0 || i >= data.hijriStarts.size - 1) null else data.hijriStarts[i] + day - 1 + hijriAdjust
    }

    fun holidaysOf(year: Int): List<Holiday> = cache.getOrPut(year) {
        val easter = easterJdn(year)
        val first = EthDate(year, 1, 1).jdn; val next = EthDate(year + 1, 1, 1).jdn
        val out = ArrayList<Holiday>()
        for (h in data.holidays) {
            val cat = h.getString("cat"); val pub = h.getBoolean("public")
            if (!pub && cat !in layers) continue
            fun add(jdn: Int) { out.add(Holiday(h.getString("id"), cat, pub, jdn, h.getJSONObject("name"))) }
            when (h.getString("rule")) {
                "fixed" -> add(EthDate(year, h.getInt("m"), h.getInt("d")).jdn)
                "genna" -> add(EthDate(year, 4, gennaDay(year)).jdn)
                "easter" -> add(easter + h.getInt("offset"))
                "irreecha" -> EthDate(year, 1, 22).let { add(it.jdn + 7 - it.weekday) }
                "hijri" -> {
                    val i = hijriIndex(first)
                    if (i >= 0) {
                        val y0 = data.hijriFirstYear + i / 12
                        for (y in y0..y0 + 2) {
                            val j = hijriJdn(y, h.getInt("m"), h.getInt("d"))
                            if (j != null && j in first until next) add(j)
                        }
                    }
                }
            }
        }
        out.sortedWith(compareBy({ it.jdn }, { !it.isPublic }))
    }

    fun on(jdn: Int) = holidaysOf(EthDate.fromJdn(jdn).year).filter { it.jdn == jdn }

    fun upcoming(jdn: Int, count: Int): List<Holiday> {
        val y = EthDate.fromJdn(jdn).year
        return (holidaysOf(y) + holidaysOf(y + 1)).filter { it.jdn >= jdn }.take(count)
    }

    fun fastSeasons(year: Int): List<FastSeason> {
        val e = easterJdn(year)
        fun at(m: Int, d: Int) = EthDate(year, m, d).jdn
        val out = ArrayList<FastSeason>()
        if ("orthodox" in layers) {
            out += FastSeason("nativity", at(3, if (year % 4 == 0) 14 else 15), at(4, gennaDay(year)) - 1)
            out += FastSeason("nineveh", e - 69, e - 67)
            out += FastSeason("lent", e - 55, e - 1)
            out += FastSeason("apostles", e + 50, at(11, 4))
            out += FastSeason("filseta", at(12, 1), at(12, 15))
        }
        if ("islamic" in layers) for (h in holidaysOf(year)) if (h.id == "ramadan") {
            val i = hijriIndex(h.jdn)
            out += FastSeason("ramadan", h.jdn, h.jdn - 1 + data.hijriStarts[i + 1] - data.hijriStarts[i])
        }
        return out.sortedBy { it.start }
    }

    fun fastOn(jdn: Int): Fast? {
        val d = EthDate.fromJdn(jdn)
        for (y in intArrayOf(d.year, d.year - 1)) for (s in fastSeasons(y))
            if (jdn in s.start..s.end) return Fast(s.id, jdn - s.start + 1, s.end - s.start + 1)
        if ("orthodox" !in layers) return null
        if (d.month == 5 && d.day == 10) return Fast("gahad", 1, 1)
        if (d.weekday != 3 && d.weekday != 5) return null
        val e = easterJdn(d.year)
        if (jdn in e until e + 50) return null
        if (d.month == 4 && d.day == gennaDay(d.year)) return null
        if (d.month == 5 && d.day == 11) return null
        return Fast("weekly", 1, 1)
    }

    fun nextFastSeason(jdn: Int): FastSeason? {
        val y = EthDate.fromJdn(jdn).year
        return (fastSeasons(y) + fastSeasons(y + 1)).firstOrNull { it.start > jdn }
    }
}
