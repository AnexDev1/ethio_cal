package com.softwareguy.zare

import com.softwareguy.zare.calendar.*
import org.json.JSONArray
import org.junit.Assert.assertEquals
import org.junit.Test
import java.io.File

/** The widgets' calendar must give exactly the answers the app gives. */
class CalendarParityTest {
    private val root = generateSequence(File("").absoluteFile) { it.parentFile }.first { File(it, "pubspec.yaml").exists() }
    private val data = CalendarData(File(root, "assets/data/calendar.json").readText())

    @Test fun matchesIcu() {
        val rows = JSONArray(File(root, "test/fixtures/icu_dates.json").readText())
        for (i in 0 until rows.length()) {
            val r = rows.getJSONArray(i)
            val g = GregDate(r.getInt(0), r.getInt(1), r.getInt(2)); val e = EthDate(r.getInt(3), r.getInt(4), r.getInt(5))
            assertEquals(e, EthDate.fromJdn(g.jdn)); assertEquals(g.jdn, e.jdn); assertEquals(g, GregDate.fromJdn(e.jdn))
        }
    }

    @Test fun matchesTheApp() {
        val days = File(root, "test/fixtures/app_almanac.txt").readLines().filter { it.isNotBlank() }
        val a = Almanac(data, setOf("national", "orthodox", "islamic", "cultural"))
        for (line in days) {
            val jdn = line.substringBefore('|').toInt(); val f = a.fastOn(jdn)
            val mine = "$jdn|${EthDate.fromJdn(jdn).run { "$year-$month-$day" }}|${a.on(jdn).joinToString(",") { it.id }}|${f?.let { "${it.id}:${it.day}/${it.total}" } ?: "-"}|${a.nextFastSeason(jdn)?.run { "$id@$start" }}|${toGeez(jdn)}"
            assertEquals(line, mine)
        }
    }
}
