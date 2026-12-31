package com.softwareguy.zare.widget

import com.softwareguy.zare.*
import org.json.JSONObject

/** What a widget draws. [w] x [h] is its natural size in dp, used for previews. */
enum class Kind(val w: Int, val h: Int, val route: String) {
    DATE(180, 180, "today"), DAY(150, 150, "today"),
    PROGRESS_ETH(320, 130, "today"), PROGRESS_GREG(320, 130, "today"),
    MONTH(320, 320, "calendar"), CLOCK(320, 150, "today"), HOLIDAY(320, 130, "calendar"),
    TODAY(320, 180, "today"), DUAL(320, 150, "calendar"), YEAR(320, 180, "calendar"),
    FASTING(320, 150, "today"), EVENT(180, 180, "events"), AGENDA(320, 220, "events"), GEEZ(180, 180, "today"),
}

data class Style(val theme: String, val opacity: Int = 100, val geez: Boolean? = null) {
    fun toJson(): String = JSONObject().put("theme", theme).put("opacity", opacity).put("geez", geez ?: JSONObject.NULL).toString()

    companion object {
        val themes = listOf("light", "dark", "glassLight", "glassDark", "month", "coffee", "dynamic")
        fun parse(json: String?, fallback: Style): Style = try {
            val j = JSONObject(json!!)
            Style(
                j.optString("theme", fallback.theme).takeIf { it in themes } ?: fallback.theme,
                j.optInt("opacity", 100).coerceIn(0, 100),
                if (j.isNull("geez")) null else j.getBoolean("geez"),
            )
        } catch (_: Exception) { fallback }
    }
}

/**
 * Every widget the launcher can place. The first 16 are the originals: their
 * class names must never change, or widgets already on people's home screens
 * would disappear.
 */
enum class Entry(val cls: Class<out BaseWidget>, val kind: Kind, val theme: String) {
    DATE_LIGHT(MyHomeWidgetProvider::class.java, Kind.DATE, "light"),
    DATE_DARK(MyHomeWidgetDarkProvider::class.java, Kind.DATE, "dark"),
    DATE_GLASS(MyHomeWidgetGlassyProvider::class.java, Kind.DATE, "glassLight"),
    DATE_GLASS_DARK(MyHomeWidgetGlassyDarkProvider::class.java, Kind.DATE, "glassDark"),
    DAY_LIGHT(MyHomeWidgetDayProvider::class.java, Kind.DAY, "light"),
    DAY_DARK(MyHomeWidgetDayDarkProvider::class.java, Kind.DAY, "dark"),
    DAY_GLASS(MyHomeWidgetDayGlassyProvider::class.java, Kind.DAY, "glassLight"),
    DAY_GLASS_DARK(MyHomeWidgetDayGlassyDarkProvider::class.java, Kind.DAY, "glassDark"),
    ETH_LIGHT(ProgressEthiopianWidgetProvider::class.java, Kind.PROGRESS_ETH, "light"),
    ETH_DARK(ProgressEthiopianWidgetDarkProvider::class.java, Kind.PROGRESS_ETH, "dark"),
    ETH_GLASS(ProgressEthiopianWidgetGlassyProvider::class.java, Kind.PROGRESS_ETH, "glassLight"),
    ETH_GLASS_DARK(ProgressEthiopianWidgetGlassyDarkProvider::class.java, Kind.PROGRESS_ETH, "glassDark"),
    GREG_LIGHT(ProgressGregorianWidgetProvider::class.java, Kind.PROGRESS_GREG, "light"),
    GREG_DARK(ProgressGregorianWidgetDarkProvider::class.java, Kind.PROGRESS_GREG, "dark"),
    GREG_GLASS(ProgressGregorianWidgetGlassyProvider::class.java, Kind.PROGRESS_GREG, "glassLight"),
    GREG_GLASS_DARK(ProgressGregorianWidgetGlassyDarkProvider::class.java, Kind.PROGRESS_GREG, "glassDark"),
    TODAY(TodayWidget::class.java, Kind.TODAY, "dark"),
    MONTH(MonthWidget::class.java, Kind.MONTH, "light"),
    CLOCK(ClockWidget::class.java, Kind.CLOCK, "dark"),
    HOLIDAY(HolidayWidget::class.java, Kind.HOLIDAY, "month"),
    YEAR(YearDotsWidget::class.java, Kind.YEAR, "dark"),
    DUAL(DualWidget::class.java, Kind.DUAL, "light"),
    FASTING(FastingWidget::class.java, Kind.FASTING, "glassDark"),
    AGENDA(AgendaWidget::class.java, Kind.AGENDA, "light"),
    EVENT(EventWidget::class.java, Kind.EVENT, "month"),
    GEEZ(GeezWidget::class.java, Kind.GEEZ, "month");

    val defaultStyle get() = Style(theme)

    companion object {
        fun of(cls: Class<*>) = entries.first { it.cls == cls }
        fun ofName(name: String) = entries.firstOrNull { it.cls.simpleName == name }
    }
}
