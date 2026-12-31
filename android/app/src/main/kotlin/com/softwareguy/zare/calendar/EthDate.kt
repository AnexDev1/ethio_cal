package com.softwareguy.zare.calendar

import java.util.Calendar
import java.util.TimeZone

private const val EPOCH = 1723856

/** A day in the Ethiopian calendar. Mirrors lib/core/calendar/eth_date.dart. */
data class EthDate(val year: Int, val month: Int, val day: Int) {
    val jdn: Int get() = EPOCH + 365 * year + Math.floorDiv(year, 4) + 30 * month + day - 31
    val weekday: Int get() = Math.floorMod(jdn, 7) + 1 // 1 = Monday
    val dayOfYear: Int get() = (month - 1) * 30 + day

    companion object {
        fun fromJdn(jdn: Int): EthDate {
            val r = Math.floorMod(jdn - EPOCH, 1461)
            val n = r % 365 + 365 * (r / 1460)
            return EthDate(4 * Math.floorDiv(jdn - EPOCH, 1461) + r / 365 - r / 1460, n / 30 + 1, n % 30 + 1)
        }

        fun daysInMonth(year: Int, month: Int) = if (month < 13) 30 else if (year % 4 == 3) 6 else 5
        fun daysInYear(year: Int) = if (year % 4 == 3) 366 else 365
    }
}

data class GregDate(val year: Int, val month: Int, val day: Int) {
    val jdn: Int
        get() {
            val a = (14 - month) / 12
            val y = year + 4800 - a
            val m = month + 12 * a - 3
            return day + (153 * m + 2) / 5 + 365 * y + y / 4 - y / 100 + y / 400 - 32045
        }

    companion object {
        fun fromJdn(jdn: Int): GregDate {
            val a = jdn + 32044
            val b = (4 * a + 3) / 146097
            val c = a - 146097 * b / 4
            val d = (4 * c + 3) / 1461
            val e = c - 1461 * d / 4
            val m = (5 * e + 2) / 153
            return GregDate(100 * b + d - 4800 + m / 10, m + 3 - 12 * (m / 10), e - (153 * m + 2) / 5 + 1)
        }

        fun daysInMonth(year: Int, month: Int) =
            (if (month == 12) GregDate(year + 1, 1, 1) else GregDate(year, month + 1, 1)).jdn - GregDate(year, month, 1).jdn
    }
}

/** A wall-clock moment: the civil day plus seconds past midnight in [zone]. */
class Moment(val millis: Long, val zone: TimeZone = TimeZone.getDefault()) {
    private val cal = Calendar.getInstance(zone).apply { timeInMillis = millis }
    val greg = GregDate(cal.get(Calendar.YEAR), cal.get(Calendar.MONTH) + 1, cal.get(Calendar.DAY_OF_MONTH))
    val jdn = greg.jdn
    val eth = EthDate.fromJdn(jdn)
    val hour = cal.get(Calendar.HOUR_OF_DAY)
    val minute = cal.get(Calendar.MINUTE)
    val secondOfDay = hour * 3600 + minute * 60 + cal.get(Calendar.SECOND)
}

/** The Ethiopian 12-hour clock. period: 0 morning, 1 afternoon, 2 evening, 3 night. */
class EthTime(minutesOfDay: Int) {
    private val h24 = minutesOfDay / 60 % 24
    val hour = ((h24 + 6) % 12).let { if (it == 0) 12 else it }
    val minute = minutesOfDay % 60
    val period = ((h24 + 18) % 24) / 6
    val label get() = "$hour:${minute.toString().padStart(2, '0')}"
}

fun toGeez(n: Int): String {
    if (n <= 0) return "$n"
    val ones = arrayOf("", "፩", "፪", "፫", "፬", "፭", "፮", "፯", "፰", "፱")
    val tens = arrayOf("", "፲", "፳", "፴", "፵", "፶", "፷", "፸", "፹", "፺")
    val groups = ArrayList<Int>()
    var v = n
    while (v > 0) { groups.add(v % 100); v /= 100 }
    val sb = StringBuilder()
    for (i in groups.indices.reversed()) {
        val g = groups[i]
        val hundreds = i % 2 == 1
        val silentOne = g == 1 && (hundreds || (i > 0 && i == groups.size - 1))
        if (!silentOne) sb.append(tens[g / 10]).append(ones[g % 10])
        if (hundreds) { if (g != 0) sb.append('፻') } else if (i > 0) sb.append('፼')
    }
    return sb.toString()
}
