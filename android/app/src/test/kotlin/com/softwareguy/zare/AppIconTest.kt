package com.softwareguy.zare

import java.util.Calendar
import org.junit.Assert.assertEquals
import org.junit.Test

class AppIconTest {
    @Test fun iconForEveryHour() {
        val expected = (0..23).map { if (it < 5 || it >= 17) AppIcon.Evening else if (it < 10) AppIcon.Sunrise else AppIcon.Day }
        assertEquals(expected, (0..23).map(AppIcon::at))
    }

    @Test fun nextChangeIsTheNextBoundary() {
        fun time(day: Int, h: Int, m: Int = 0, s: Int = 0) = Calendar.getInstance().apply { clear(); set(2026, 8, day, h, m, s) }.timeInMillis
        assertEquals(time(24, 5, 0, 1), AppIcon.nextChange(time(24, 0)))
        assertEquals(time(24, 10, 0, 1), AppIcon.nextChange(time(24, 5, 0, 1)))
        assertEquals(time(24, 17, 0, 1), AppIcon.nextChange(time(24, 12, 30)))
        assertEquals(time(25, 5, 0, 1), AppIcon.nextChange(time(24, 23, 59)))
    }
}
