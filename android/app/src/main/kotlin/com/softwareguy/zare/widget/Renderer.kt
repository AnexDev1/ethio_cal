package com.softwareguy.zare.widget

import android.content.Context
import android.content.res.Configuration
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.Rect
import android.graphics.RectF
import android.graphics.Typeface
import android.os.Build
import android.text.TextPaint
import android.text.TextUtils
import com.softwareguy.zare.Store
import com.softwareguy.zare.calendar.EthDate
import com.softwareguy.zare.calendar.EthTime
import com.softwareguy.zare.calendar.GregDate
import com.softwareguy.zare.calendar.Moment
import com.softwareguy.zare.calendar.toGeez
import kotlin.math.ceil
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sqrt

class Palette(val bg: Int, val fg: Int, val sub: Int, val off: Int, val accent: Int, val onAccent: Int)

fun luminance(c: Int): Double {
    fun ch(v: Int) = (v / 255.0).let { if (it <= 0.03928) it / 12.92 else Math.pow((it + 0.055) / 1.055, 2.4) }
    return 0.2126 * ch(Color.red(c)) + 0.7152 * ch(Color.green(c)) + 0.0722 * ch(Color.blue(c))
}

fun mix(a: Int, b: Int, t: Float) = Color.rgb(
    (Color.red(a) + (Color.red(b) - Color.red(a)) * t).toInt(),
    (Color.green(a) + (Color.green(b) - Color.green(a)) * t).toInt(),
    (Color.blue(a) + (Color.blue(b) - Color.blue(a)) * t).toInt(),
)

private const val INK = 0xFF1F1612.toInt()

/** Black-brown or white, whichever reads better on [c]. */
fun onColor(c: Int) = if (luminance(c) > 0.3) INK else Color.WHITE

/**
 * Draws a widget at any size. One renderer serves the home screen, the live
 * previews inside the app and the images in the launcher's widget picker.
 */
class Renderer(
    private val c: Context,
    private val store: Store,
    private val kind: Kind,
    private val style: Style,
    private val wDp: Float,
    private val hDp: Float,
    private val d: Float,
    private val now: Moment = Moment(System.currentTimeMillis(), store.zone),
    /** The live clock is a real TextClock on the home screen, but drawn in previews. */
    private val drawTime: Boolean = false,
) {
    private val w = wDp * d
    private val h = hDp * d
    private val bmp: Bitmap = Bitmap.createBitmap(max(1, w.toInt()), max(1, h.toInt()), Bitmap.Config.ARGB_8888)
    private val cv = Canvas(bmp)
    private val fill = Paint(Paint.ANTI_ALIAS_FLAG)
    private val lang = store.lang
    private val data = store.data
    private val geez = style.geez ?: store.geez
    private val eth = now.eth
    private val monthColor = Color.parseColor(data.monthColors[eth.month - 1])
    private val p = palette()
    val foreground: Int get() = p.fg

    private fun num(n: Int) = if (geez) toGeez(n) else "$n"
    private fun monthName(m: Int) = data.months(lang)[m - 1]
    private val weekday = data.weekdays(lang)[eth.weekday - 1]
    private val gregLabel = "${data.gregorianMonths(lang)[now.greg.month - 1]} ${now.greg.day}"

    private fun palette(): Palette {
        fun alpha(col: Int, base: Int) = Color.argb(base * style.opacity / 100, Color.red(col), Color.green(col), Color.blue(col))
        val light = Color.WHITE; val darkText = 0xFF1A1A1A.toInt()
        // The month colour, nudged until it is readable as text on [on].
        fun accentOn(on: Int): Int {
            var a = monthColor; var i = 0
            fun contrast() = (max(luminance(a), luminance(on)) + 0.05) / (min(luminance(a), luminance(on)) + 0.05)
            while (contrast() < 3.6 && i++ < 12) a = mix(a, if (luminance(on) > 0.4) INK else Color.WHITE, 0.12f)
            return a
        }
        return when (style.theme) {
            "dark" -> {
                val bg = if (kind == Kind.DATE || kind == Kind.DAY) 0xFF2C2C2C.toInt() else 0xFF151515.toInt()
                val a = accentOn(bg); Palette(alpha(bg, 255), light, 0xFFB3B3B3.toInt(), 0xFF5C5C5C.toInt(), a, onColor(a))
            }
            "glassLight" -> { val a = accentOn(light); Palette(alpha(light, 204), darkText, 0xFF3F3F3F.toInt(), 0xFFA6A6A6.toInt(), a, onColor(a)) }
            "glassDark" -> { val a = accentOn(0xFF1A1A1A.toInt()); Palette(alpha(0xFF151515.toInt(), 204), light, 0xFFDADADA.toInt(), 0xFF888888.toInt(), a, onColor(a)) }
            "month" -> { val fg = onColor(monthColor); Palette(alpha(monthColor, 255), fg, mix(monthColor, fg, 0.82f), mix(monthColor, fg, 0.28f), fg, monthColor) }
            "coffee" -> { val bg = 0xFF2A1D16.toInt(); val a = accentOn(bg); Palette(alpha(bg, 255), 0xFFF7EFE6.toInt(), 0xFFC9B8A8.toInt(), 0xFF5D4A3E.toInt(), a, onColor(a)) }
            "dynamic" -> {
                val night = c.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK == Configuration.UI_MODE_NIGHT_YES
                fun sys(day: Int, dark: Int, fallback: Int) = if (Build.VERSION.SDK_INT >= 31) c.getColor(if (night) dark else day) else fallback
                if (Build.VERSION.SDK_INT >= 31) {
                    val bg = sys(android.R.color.system_accent1_50, android.R.color.system_neutral1_900, light)
                    val a = sys(android.R.color.system_accent1_600, android.R.color.system_accent1_200, monthColor)
                    Palette(alpha(bg, 255), sys(android.R.color.system_neutral1_900, android.R.color.system_neutral1_50, darkText),
                        sys(android.R.color.system_neutral2_700, android.R.color.system_neutral2_300, 0xFF666666.toInt()),
                        sys(android.R.color.system_accent1_200, android.R.color.system_neutral2_700, 0xFFD3D3D3.toInt()), a, onColor(a))
                } else { val a = accentOn(light); Palette(alpha(light, 255), darkText, 0xFF666666.toInt(), 0xFFD3D3D3.toInt(), a, onColor(a)) }
            }
            else -> { val a = accentOn(light); Palette(alpha(light, 255), darkText, 0xFF666666.toInt(), 0xFFD3D3D3.toInt(), a, onColor(a)) }
        }
    }

    // ---- drawing helpers -------------------------------------------------

    private fun pen(size: Float, color: Int, weight: Int = 500, serif: Boolean = false, width: Int = 100, mono: Boolean = false) =
        TextPaint(Paint.ANTI_ALIAS_FLAG or Paint.SUBPIXEL_TEXT_FLAG).apply {
            textSize = size; this.color = color
            typeface = when { mono -> Typeface.MONOSPACE; serif -> Fonts.serif(c, weight); else -> Fonts.sans(c, weight, width) }
        }

    /** Shrinks [pen] until [s] fits in [maxW]. */
    private fun fit(s: String, pen: TextPaint, maxW: Float): TextPaint {
        val m = pen.measureText(s)
        if (m > maxW && m > 0) pen.textSize = pen.textSize * maxW / m
        return pen
    }

    private fun bounds(s: String, pen: Paint) = Rect().also { pen.getTextBounds(s, 0, s.length, it) }

    /** Draws with the visible glyphs' top at [top]; returns the glyphs' bottom. */
    private fun drawTop(s: String, x: Float, top: Float, pen: TextPaint, align: Paint.Align = Paint.Align.LEFT): Float {
        pen.textAlign = Paint.Align.LEFT
        val b = bounds(s, pen); val m = pen.measureText(s)
        val left = when (align) { Paint.Align.CENTER -> x - m / 2; Paint.Align.RIGHT -> x - m; else -> x }
        cv.drawText(s, left, top - b.top, pen)
        return top + b.height()
    }

    /** Draws vertically centred on [cy], measured on a reference glyph so rows line up. */
    private fun drawMid(s: String, x: Float, cy: Float, pen: TextPaint, align: Paint.Align = Paint.Align.LEFT, maxW: Float = Float.MAX_VALUE) {
        val t = if (pen.measureText(s) > maxW) TextUtils.ellipsize(s, pen, maxW, TextUtils.TruncateAt.END).toString() else s
        val b = bounds("0", pen); val m = pen.measureText(t)
        val left = when (align) { Paint.Align.CENTER -> x - m / 2; Paint.Align.RIGHT -> x - m; else -> x }
        cv.drawText(t, left, cy - b.exactCenterY(), pen)
    }

    private fun dot(x: Float, y: Float, r: Float, color: Int) { fill.color = color; cv.drawCircle(x, y, r, fill) }
    private fun box(l: Float, t: Float, r: Float, b: Float, rad: Float, color: Int) { fill.color = color; cv.drawRoundRect(l, t, r, b, rad, rad, fill) }

    /** The month's woven band. Drawn as square cells, the way a loom would. */
    private fun tibeb(l: Float, t: Float, r: Float, height: Float, main: Int, tint: Int, ink: Int) {
        val q = data.tibeb[eth.month - 1]
        val cell = height / 9; val cols = ceil((r - l) / cell).toInt()
        fill.isAntiAlias = false
        for (col in 0 until cols) for (row in 0 until 9) {
            val cc = (col % 12).let { if (it > 6) 12 - it else it }
            val ch = q[if (row > 4) 8 - row else row][cc]
            if (ch == '.') continue
            fill.color = when (ch) { '1' -> main; '2' -> tint; else -> ink }
            val x = l + col * cell; val y = t + row * cell
            cv.drawRect(x, y, min(x + cell, r), y + cell, fill)
        }
        fill.isAntiAlias = true
    }

    private fun wovenBand(l: Float, t: Float, r: Float, height: Float) =
        tibeb(l, t, r, height, p.accent, mix(p.accent, p.bg or 0xFF000000.toInt(), 0.45f), p.fg)

    // ---- entry point -----------------------------------------------------

    fun render(): Bitmap {
        val clip = Path().apply { addRoundRect(RectF(0f, 0f, w, h), cornerRadius(), cornerRadius(), Path.Direction.CW) }
        // Painted as a shape first so the edge is anti-aliased, then clipped.
        fill.color = p.bg; cv.drawPath(clip, fill); cv.clipPath(clip)
        when (kind) {
            Kind.DATE -> date(); Kind.DAY -> day()
            Kind.PROGRESS_ETH -> progress(true); Kind.PROGRESS_GREG -> progress(false)
            Kind.MONTH -> month(); Kind.CLOCK -> clock(); Kind.HOLIDAY -> holiday(); Kind.TODAY -> today()
            Kind.DUAL -> dual(); Kind.YEAR -> year(); Kind.FASTING -> fasting(); Kind.EVENT -> event()
            Kind.AGENDA -> agenda(); Kind.GEEZ -> geezTile()
        }
        return bmp
    }

    private fun cornerRadius(): Float {
        val r = if (Build.VERSION.SDK_INT >= 31) c.resources.getDimension(android.R.dimen.system_app_widget_background_radius) / c.resources.displayMetrics.density else 22f
        return min(r * d, min(w, h) / 2)
    }

    /** What a screen reader says for the widget. */
    fun describe(): String {
        val full = "$weekday, ${monthName(eth.month)} ${eth.day} ${eth.year}. $gregLabel ${now.greg.year}"
        return when (kind) {
            Kind.PROGRESS_ETH, Kind.PROGRESS_GREG -> rows(kind == Kind.PROGRESS_ETH).joinToString(", ") { "${it.first} ${it.second}%" }
            Kind.HOLIDAY -> store.almanac.upcoming(now.jdn, 1).firstOrNull()?.let { "${it.name(lang)}, ${it.jdn - now.jdn} ${data.ui("daysLeft", lang)}" } ?: full
            else -> full
        }
    }

    // ---- the original widgets ---------------------------------------------

    private fun date() {
        val pad = min(w, h) * 0.09f; val inner = w - 2 * pad
        val md = "${monthName(eth.month)} ${num(eth.day)}"; val y = num(eth.year)
        val wide = w / h > 1.5f
        val lines = if (wide) listOf("$md $y") else listOf(md, y)
        val big = pen(min(h * (if (wide) 0.30f else 0.21f), 64 * d), p.fg, 700)
        lines.forEach { fit(it, big, inner) }
        val mid = pen(big.textSize * 0.62f, p.sub, 500)
        val small = pen(max(big.textSize * 0.42f, 10 * d), p.sub, 500)
        val gap = big.textSize * 0.34f
        val showGreg = hDp >= 96
        val heights = lines.map { bounds(it, big).height() }
        var total = heights.sum() + gap * (lines.size - 1) + gap + bounds(weekday, mid).height()
        if (showGreg) total += gap + bounds(gregLabel, small).height()
        var t = (h - total) / 2
        for (l in lines) t = drawTop(l, w / 2, t, big, Paint.Align.CENTER) + gap
        t = drawTop(weekday, w / 2, t, mid, Paint.Align.CENTER) + gap
        if (showGreg) drawTop(gregLabel, w / 2, t, small, Paint.Align.CENTER)
    }

    private fun day() {
        val f = fit(weekday, pen(min(h * 0.36f, 72 * d), p.fg, 700), w * 0.82f)
        val b = bounds(weekday, f)
        drawTop(weekday, w / 2, (h - b.height()) / 2, f, Paint.Align.CENTER)
    }

    private fun rows(ethiopian: Boolean): List<Pair<String, Int>> {
        val s = now.secondOfDay / 86400.0
        fun pct(done: Double, of: Int) = (done / of * 100).toInt().coerceIn(0, 100)
        return if (ethiopian) listOf(
            weekday.uppercase() to pct(s, 1),
            "${data.ui("week", lang).uppercase()} ${num((eth.dayOfYear - 1) / 7 + 1)}" to pct(eth.weekday - 1 + s, 7),
            "${monthName(eth.month).uppercase()} ${num(eth.day)}" to pct(eth.day - 1 + s, EthDate.daysInMonth(eth.year, eth.month)),
            num(eth.year) to pct(eth.dayOfYear - 1 + s, EthDate.daysInYear(eth.year)),
        ) else {
            val g = now.greg; val doy = g.jdn - GregDate(g.year, 1, 1).jdn
            listOf(
                data.weekdays("en")[eth.weekday - 1].uppercase() to pct(s, 1),
                "WEEK ${doy / 7 + 1}" to pct(eth.weekday - 1 + s, 7),
                "${data.gregorianMonths("en")[g.month - 1].uppercase()} ${g.day}" to pct(g.day - 1 + s, GregDate.daysInMonth(g.year, g.month)),
                "${g.year}" to pct(doy + s, GregDate(g.year + 1, 1, 1).jdn - GregDate(g.year, 1, 1).jdn),
            )
        }
    }

    private fun progress(ethiopian: Boolean) {
        val padX = max(12 * d, w * 0.045f); val padY = max(8 * d, h * 0.09f)
        val all = rows(ethiopian)
        val n = min(all.size, max(1, ((h - padY * 2) / (17 * d)).toInt()))
        val shown = all.take(n)
        val rowH = (h - padY * 2) / n
        val f = pen(min(rowH * 0.42f, w * 0.043f).coerceIn(8 * d, 22 * d), p.fg, mono = true)
        val labelMax = w * 0.32f
        shown.forEach { fit(it.first, f, labelMax) }
        val labelW = shown.maxOf { f.measureText(it.first) }
        val pctW = f.measureText("100%")
        val x0 = padX + labelW + f.textSize * 0.9f; val x1 = w - padX - pctW - f.textSize * 0.6f
        val step = (x1 - x0) / 19; val r = min(step * 0.26f, rowH * 0.115f); val gap = max(r * 1.65f, min(step * 0.5f, rowH * 0.2f))
        shown.forEachIndexed { i, (label, pct) ->
            val cy = padY + rowH * (i + 0.5f)
            drawMid(label, padX, cy, f)
            drawMid("$pct%", w - padX, cy, f, Paint.Align.RIGHT)
            val filled = if (pct == 100) 40 else pct * 40 / 100
            for (k in 0 until 20) {
                dot(x0 + k * step, cy - gap, r, if (2 * k < filled) p.fg else p.off)
                dot(x0 + k * step, cy + gap, r, if (2 * k + 1 < filled) p.fg else p.off)
            }
        }
    }

    // ---- new widgets --------------------------------------------------------

    private fun month() {
        val pad = max(12 * d, w * 0.05f); val inner = w - 2 * pad
        val roomy = hDp >= 230
        val title = fit(monthName(eth.month), pen(if (roomy) 24 * d else 16 * d, p.accent, 700, serif = true), inner * 0.6f)
        var y = pad
        val headH = title.textSize
        drawMid(monthName(eth.month), pad, y + headH / 2, title)
        drawMid(num(eth.year), w - pad, y + headH / 2, pen(title.textSize * 0.62f, p.sub, 500), Paint.Align.RIGHT)
        y += headH + (if (roomy) 9 * d else 5 * d)
        if (roomy) { wovenBand(pad, y, w - pad, 13.5f * d); y += 21 * d }
        val offset = Math.floorMod(EthDate(eth.year, eth.month, 1).weekday - store.weekStart, 7)
        val days = EthDate.daysInMonth(eth.year, eth.month)
        val nRows = (offset + days + 6) / 7
        val cw = inner / 7
        val headerH = if (hDp >= 150) 16 * d else 0f
        if (headerH > 0) for (i in 0 until 7) {
            val wd = data.weekdaysShort(lang)[(store.weekStart - 1 + i) % 7]
            drawMid(wd, pad + cw * (i + 0.5f), y + headerH / 2, fit(wd, pen(10 * d, p.sub, 500), cw * 0.9f), Paint.Align.CENTER)
        }
        y += headerH
        val ch = (h - y - pad * 0.7f) / nRows
        val dual = ch > 29 * d && cw > 26 * d
        val size = min(cw * 0.42f, ch * (if (dual) 0.4f else 0.52f))
        val holidays = store.almanac.holidaysOf(eth.year).associateBy { it.jdn }
        val eventDays = store.events
        for (day in 1..days) {
            val i = offset + day - 1
            val cx = pad + cw * (i % 7 + 0.5f); val cy = y + ch * (i / 7 + 0.5f)
            val jdn = EthDate(eth.year, eth.month, day).jdn
            val isToday = day == eth.day; val hol = holidays[jdn]
            if (isToday) { val s = min(cw, ch) * 0.46f; box(cx - s, cy - s, cx + s, cy + s, s * 0.55f, p.accent) }
            val color = when { isToday -> p.onAccent; hol != null -> p.accent; else -> p.fg }
            val f = fit(num(day), pen(size, color, if (isToday || hol != null) 800 else 500), cw * 0.72f)
            drawMid(num(day), cx, if (dual) cy - size * 0.24f else cy, f, Paint.Align.CENTER)
            if (dual) drawMid("${GregDate.fromJdn(jdn).day}", cx, cy + size * 0.62f, pen(size * 0.52f, if (isToday) p.onAccent else p.sub, 500), Paint.Align.CENTER)
            if (!isToday && eventDays.any { it.nextOn(jdn) == jdn }) dot(cx + cw * 0.34f, cy - ch * 0.28f, 2 * d, p.accent)
        }
    }

    /** Text size of the live clock, shared with the RemoteViews TextClock. */
    fun clockTextPx() = min(h * 0.42f, w * 0.25f)

    private fun clock() {
        val time = clockTextPx()
        // 24 hours as dots, starting at the Ethiopian day's first hour: sunrise.
        val pad = w * 0.09f; val step = (w - 2 * pad) / 47; val r = min(step * 0.33f, 3 * d)
        val done = Math.floorMod(now.secondOfDay - 6 * 3600, 86400) / 1800
        val yDots = h / 2 - time * 0.66f
        if (yDots > r * 3) for (i in 0 until 48) dot(pad + i * step, yDots, if (i == done) r * 1.6f else r, if (i <= done) p.accent else p.off)
        val t = EthTime(now.hour * 60 + now.minute)
        if (drawTime) drawMid(t.label, w / 2, h / 2, pen(time, p.fg, 700, width = 110), Paint.Align.CENTER)
        val caption = "${data.periods(lang)[t.period]}  ·  $weekday  ·  ${monthName(eth.month)} ${num(eth.day)}"
        val cap = fit(caption, pen(min(15 * d, h * 0.12f), p.sub, 500), w - 2 * pad)
        val yCap = h / 2 + time * 0.68f
        if (yCap + cap.textSize < h) drawMid(caption, w / 2, yCap, cap, Paint.Align.CENTER)
    }

    private fun countdown(title: String, jdn: Int, color: Int? = null) {
        val left = jdn - now.jdn; val pad = max(14 * d, min(w, h) * 0.1f)
        val e = EthDate.fromJdn(jdn); val g = GregDate.fromJdn(jdn)
        val dateLine = "${monthName(e.month)} ${num(e.day)}  ·  ${data.gregorianMonths(lang)[g.month - 1]} ${g.day}"
        val big = if (left == 0) data.ui("today", lang) else num(left)
        val small = data.ui("daysLeft", lang)
        if (w / h > 1.5f) {
            val numPen = fit(big, pen(h * 0.5f, p.fg, 800, width = 90), w * 0.34f)
            val numW = max(numPen.measureText(big), if (left == 0) 0f else 58 * d)
            val cy = h * 0.42f
            drawMid(big, pad, cy, numPen)
            if (left > 0) drawMid(small, pad, h * 0.8f, fit(small, pen(12 * d, p.sub, 500), w * 0.32f))
            val x = pad + max(numW, w * 0.32f) + 14 * d; val room = w - x - pad
            drawName(title, x, h * 0.32f, pen(min(20 * d, h * 0.19f), p.fg, 700, serif = true), room)
            drawMid(dateLine, x, h * 0.55f, fit(dateLine, pen(min(13 * d, h * 0.12f), p.sub, 500), room))
            // One dot per day still to wait, up to thirty.
            val step = room / 14; val r = step * 0.22f; val shown = min(left, 28)
            for (i in 0 until 28) dot(x + r + (i % 14) * step, h * 0.75f + (i / 14) * step * 0.85f, r, if (i < shown) p.fg else p.off)
        } else {
            val hasBand = hDp >= 120
            if (hasBand) wovenBand(0f, 0f, w, 13.5f * d)
            val top = if (hasBand) 24 * d else pad
            val titlePen = fit(title, pen(min(18 * d, h * 0.13f), p.fg, 700, serif = true), (w - 2 * pad) * 1.25f)
            drawMid(title, pad, top + titlePen.textSize * 0.6f, titlePen, maxW = w - 2 * pad)
            val numPen = fit(big, pen(h * 0.36f, p.fg, 800, width = 90), w - 2 * pad)
            drawMid(big, pad, h * 0.55f, numPen)
            if (left > 0) drawMid(small, pad, h * 0.79f, fit(small, pen(13 * d, p.sub, 500), w - 2 * pad))
            if (hDp >= 110) drawMid(dateLine, pad, h * 0.9f, fit(dateLine, pen(11 * d, p.sub, 500), w - 2 * pad))
        }
        if (color != null) box(w - pad - 8 * d, pad, w - pad, pad + 8 * d, 4 * d, color)
    }

    /**
     * Draws a name in [room]: a little smaller if it is long, and without its
     * bracketed part if that is still too wide.
     */
    private fun drawName(name: String, x: Float, cy: Float, pen: TextPaint, room: Float) {
        val least = 0.78f
        val s = if (pen.measureText(name) * least > room * 0.96f) name.substringBefore(" (") else name
        val wide = pen.measureText(s)
        if (wide > room * 0.98f) pen.textSize *= max(least, room * 0.97f / wide)
        drawMid(s, x, cy, pen, maxW = room)
    }

    /** "Today", "Tomorrow" or "5 days". */
    private fun away(jdn: Int): String = when (val n = jdn - now.jdn) {
        0 -> data.ui("today", lang); 1 -> data.ui("tomorrow", lang); else -> data.ui("days", lang).replace("{n}", num(n))
    }

    private fun holiday() { store.almanac.upcoming(now.jdn, 1).firstOrNull()?.let { countdown(it.name(lang), it.jdn) } ?: date() }

    private fun nextEvent() = store.events.mapNotNull { e -> e.nextOn(now.jdn)?.let { e to it } }
        .sortedWith(compareBy({ !it.first.pinned }, { it.second })).firstOrNull()

    private fun event() {
        val e = nextEvent()
        if (e != null) return countdown(e.first.title, e.second)
        val a = data.ui("noEvents", lang); val b = data.ui("addEvent", lang); val room = w * 0.84f
        drawMid(a, w / 2, h * 0.44f, fit(a, pen(16 * d, p.fg, 700), room), Paint.Align.CENTER)
        drawMid(b, w / 2, h * 0.44f + 24 * d, fit(b, pen(12 * d, p.sub, 500), room), Paint.Align.CENTER)
    }

    private fun today() {
        val wide = w / h > 1.35f
        val panel = if (wide) min(w * 0.42f, h * 1.05f) else w
        val pc = if (style.theme == "month") onColor(monthColor) else if (style.theme == "dynamic") p.accent else monthColor
        val on = if (style.theme == "month") monthColor else onColor(pc)
        val band = min(13.5f * d, h * 0.1f)
        val panelH = if (wide) h else h * 0.62f
        fill.color = pc; cv.drawRect(0f, 0f, panel, panelH, fill)
        tibeb(0f, panelH - band * 1.5f, panel, band, on, mix(pc, on, 0.45f), mix(pc, on, 0.75f))
        val numArea = panelH - band * 1.5f
        val number = num(eth.day)
        val f = fit(number, pen(numArea * 0.62f, on, 900, serif = geez, width = 110), panel * 0.78f)
        drawMid(number, panel / 2, numArea * 0.53f, f, Paint.Align.CENTER)
        val pad = 14 * d
        if (wide) {
            val x = panel + pad; val room = w - x - pad
            val wd = fit(weekday, pen(min(26 * d, h * 0.17f), p.fg, 700, serif = true), room)
            var y = h * 0.17f
            drawMid(weekday, x, y, wd)
            val my = "${monthName(eth.month)} ${num(eth.year)}"
            y += h * 0.17f; drawMid(my, x, y, fit(my, pen(min(16 * d, h * 0.1f), p.fg, 600), room))
            val gl = "$gregLabel, ${now.greg.year}"
            y += h * 0.13f; drawMid(gl, x, y, fit(gl, pen(min(13 * d, h * 0.085f), p.sub, 500), room))
            val fast = store.almanac.fastOn(now.jdn); val hol = store.almanac.on(now.jdn).firstOrNull()
            val next = store.almanac.upcoming(now.jdn + 1, 1).firstOrNull()
            val l1 = hol?.name(lang) ?: fast?.let { data.fast(it.id, lang) }
            val count = fast?.takeIf { hol == null && it.total > 1 }?.let { "${num(it.day)}/${num(it.total)}" } ?: ""
            val lf = pen(min(13 * d, h * 0.085f), p.fg, 600)
            y = h * 0.7f
            if (l1 != null) { dot(x + 3 * d, y, 3 * d, p.accent); drawMid(count, w - pad, y, lf, Paint.Align.RIGHT)
                drawName(l1, x + 12 * d, y, TextPaint(lf), room - 20 * d - lf.measureText(count)) }
            if (next != null) {
                y = h * 0.85f; val s = away(next.jdn); val sf = pen(lf.textSize, p.sub, 500)
                dot(x + 3 * d, y, 3 * d, p.off); drawMid(s, w - pad, y, sf, Paint.Align.RIGHT)
                drawName(next.name(lang), x + 12 * d, y, TextPaint(sf), room - 20 * d - sf.measureText(s))
            }
        } else {
            val rest = h - panelH
            drawMid(weekday, w / 2, panelH + rest * 0.33f, fit(weekday, pen(rest * 0.32f, p.fg, 700, serif = true), w - 2 * pad), Paint.Align.CENTER)
            val my = "${monthName(eth.month)} ${num(eth.year)}"
            drawMid(my, w / 2, panelH + rest * 0.72f, fit(my, pen(rest * 0.2f, p.sub, 500), w - 2 * pad), Paint.Align.CENTER)
        }
    }

    private fun dual() {
        val across = w >= h
        val pc = if (style.theme == "month") onColor(monthColor) else if (style.theme == "dynamic") p.accent else monthColor
        val on = if (style.theme == "month") monthColor else onColor(pc)
        fill.color = pc
        if (across) cv.drawRect(0f, 0f, w / 2, h, fill) else cv.drawRect(0f, 0f, w, h / 2, fill)
        fun half(l: Float, t: Float, pw: Float, ph: Float, top: String, n: String, bottom: String, main: Int, sub: Int, serif: Boolean) {
            val cx = l + pw / 2; val room = pw * 0.84f
            drawMid(top, cx, t + ph * 0.2f, fit(top, pen(min(15 * d, ph * 0.12f), sub, 600), room), Paint.Align.CENTER)
            drawMid(n, cx, t + ph * 0.51f, fit(n, pen(ph * 0.42f, main, 800, serif = serif, width = 105), room), Paint.Align.CENTER)
            drawMid(bottom, cx, t + ph * 0.82f, fit(bottom, pen(min(15 * d, ph * 0.12f), sub, 500), room), Paint.Align.CENTER)
        }
        val hw = if (across) w / 2 else w; val hh = if (across) h else h / 2
        half(0f, 0f, hw, hh, weekday, num(eth.day), "${monthName(eth.month)} ${num(eth.year)}", on, mix(pc, on, 0.85f), geez)
        half(if (across) hw else 0f, if (across) 0f else hh, hw, hh, data.weekdays("en")[eth.weekday - 1], "${now.greg.day}",
            "${data.gregorianMonths("en")[now.greg.month - 1]} ${now.greg.year}", p.fg, p.sub, false)
    }

    private fun year() {
        val total = EthDate.daysInYear(eth.year); val pad = max(14 * d, w * 0.05f)
        val footer = if (hDp >= 90) 24 * d else 0f
        val gw = w - 2 * pad; val gh = h - 2 * pad - footer
        var cols = ceil(sqrt(total * gw / gh)).toInt().coerceAtLeast(1)
        while (ceil(total / cols.toFloat()) * (gw / cols) > gh + 1) cols++
        val step = gw / cols; val r = step * 0.3f
        val holidays = store.almanac.holidaysOf(eth.year).filter { it.isPublic }.map { it.jdn - EthDate(eth.year, 1, 1).jdn }.toSet()
        val nRows = ceil(total / cols.toFloat()).toInt(); val y0 = pad + (gh - nRows * step) / 2 + step / 2
        for (i in 0 until total) {
            val x = pad + step * (i % cols + 0.5f); val y = y0 + step * (i / cols)
            val isToday = i == eth.dayOfYear - 1
            when {
                isToday -> dot(x, y, r * 1.55f, p.accent)
                i in holidays -> dot(x, y, r * 1.2f, if (i < eth.dayOfYear) p.accent else mix(p.accent, p.bg or 0xFF000000.toInt(), 0.35f))
                i < eth.dayOfYear -> dot(x, y, r, p.fg)
                else -> dot(x, y, r, p.off)
            }
        }
        if (footer > 0) {
            val cy = h - pad * 0.72f - 5 * d; val pct = eth.dayOfYear * 100 / total
            drawMid("${num(eth.year)}  ·  $pct%", pad, cy, pen(13 * d, p.fg, 700), maxW = gw * 0.5f)
            val left = "${num(total - eth.dayOfYear)} ${data.ui("yearLeft", lang)}"
            drawMid(left, w - pad, cy, pen(13 * d, p.sub, 500), Paint.Align.RIGHT, gw * 0.55f)
        }
    }

    private fun fasting() {
        val pad = max(14 * d, w * 0.055f); val room = w - 2 * pad
        val fast = store.almanac.fastOn(now.jdn)
        val season = fast?.takeIf { it.total > 1 }
        val next = store.almanac.nextFastSeason(now.jdn)
        val title = fast?.let { data.fast(it.id, lang) } ?: data.ui("noFast", lang)
        val sub = when {
            season != null -> data.ui("dayOf", lang).replace("{a}", num(season.day)).replace("{b}", num(season.total))
            next != null -> "${data.fast(next.id, lang)}  ·  ${num(next.start - now.jdn)} ${data.ui("daysLeft", lang)}"
            else -> "$weekday, ${monthName(eth.month)} ${num(eth.day)}"
        }
        val tf = fit(title, pen(min(22 * d, h * 0.17f), p.fg, 700, serif = true), room)
        fun heading(y: Float) {
            drawMid(title, pad, y, tf)
            drawMid(sub, pad, y + tf.textSize * 1.25f, pen(min(14 * d, h * 0.11f), p.sub, 500), maxW = room)
        }
        if (season == null) {
            heading(h * 0.38f)
            if (hDp >= 100) wovenBand(pad, h * 0.74f, w - pad, min(13.5f * d, h * 0.1f))
            return
        }
        val head = tf.textSize * 1.75f + 16 * d; val area = h - head - 2 * pad
        if (area < 8 * d) return heading(h * 0.38f)
        var cols = season.total
        while (cols > 1 && ceil(season.total / (cols - 1f)) * (room / (cols - 1)) <= area && room / cols < 20 * d) cols--
        val step = min(room / cols, 20 * d); val r = step * 0.32f
        val dots = ceil(season.total / cols.toFloat()) * step
        val start = (h - head - dots) / 2; val top = start + head
        heading(start + tf.textSize * 0.5f)
        for (i in 0 until season.total) {
            val x = pad + step * (i % cols + 0.5f) - (step / 2 - r); val y = top + step * (i / cols + 0.5f)
            dot(x, y, if (i == season.day - 1) r * 1.4f else r, if (i < season.day) p.accent else p.off)
        }
    }

    private fun agenda() {
        val pad = max(14 * d, w * 0.05f)
        val items = (store.almanac.upcoming(now.jdn, 8).map { Triple(it.jdn, it.name(lang), if (style.theme == "month") p.fg else p.accent) } +
            store.events.mapNotNull { e -> e.nextOn(now.jdn)?.let { Triple(it, e.title, e.color) } }).sortedBy { it.first }
        val headH = if (hDp >= 130) 30 * d else 0f
        if (headH > 0) {
            drawMid("$weekday, ${monthName(eth.month)} ${num(eth.day)}", pad, pad + 8 * d, pen(17 * d, p.fg, 700, serif = true), maxW = w - 2 * pad)
        }
        val top = pad + headH; val n = max(1, ((h - top - pad * 0.6f) / (38 * d)).toInt()); val rowH = (h - top - pad * 0.6f) / n
        items.take(n).forEachIndexed { i, (jdn, name, color) ->
            val cy = top + rowH * (i + 0.5f); val s = min(15 * d, rowH * 0.42f); val e = EthDate.fromJdn(jdn)
            box(pad, cy - s, pad + 2 * s, cy + s, s * 0.6f, color)
            drawMid(num(e.day), pad + s, cy, fit(num(e.day), pen(s * 0.95f, onColor(color), 800), s * 1.6f), Paint.Align.CENTER)
            val rel = if (jdn - now.jdn <= 30) away(jdn) else monthName(e.month)
            val rf = pen(min(12 * d, rowH * 0.32f), p.sub, 500); val rw = rf.measureText(rel)
            drawMid(rel, w - pad, cy, rf, Paint.Align.RIGHT)
            drawName(name, pad + 2 * s + 11 * d, cy, pen(min(14.5f * d, rowH * 0.38f), p.fg, 600), w - 2 * pad - 2 * s - rw - 22 * d)
        }
    }

    private fun geezTile() {
        val band = min(13.5f * d, h * 0.09f)
        wovenBand(0f, band * 0.6f, w, band); wovenBand(0f, h - band * 1.6f, w, band)
        val f = fit(toGeez(eth.day), pen(h * 0.44f, p.fg, 700, serif = true), w * 0.8f)
        val b = bounds(toGeez(eth.day), f)
        val label = "${monthName(eth.month)}  ·  $weekday"
        val lf = fit(label, pen(min(15 * d, h * 0.09f), p.sub, 600), w * 0.84f)
        val gap = 12 * d; val lb = bounds(label, lf); val total = b.height() + gap + lb.height()
        val t = drawTop(toGeez(eth.day), w / 2, (h - total) / 2, f, Paint.Align.CENTER)
        drawTop(label, w / 2, t + gap, lf, Paint.Align.CENTER)
    }
}
