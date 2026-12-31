package com.softwareguy.zare.widget

import android.content.Context
import android.graphics.Typeface
import android.graphics.fonts.Font
import android.graphics.fonts.FontFamily
import android.os.Build

/** The app's own fonts (from Flutter's assets), with Ethiopic as a fallback for Latin text. */
object Fonts {
    private const val DIR = "flutter_assets/assets/fonts/"
    private val cache = HashMap<String, Typeface>()

    /** Roboto Flex for Latin and digits, Noto Sans Ethiopic for everything Ge'ez. */
    fun sans(c: Context, weight: Int, width: Int = 100) = get("sans$weight/$width") {
        build(c, "RobotoFlex-Regular.ttf", "'wght' $weight, 'wdth' $width", "NotoSansEthiopic-VF.ttf", weight)
    }

    fun serif(c: Context, weight: Int) = get("serif$weight") {
        build(c, "NotoSerifEthiopic-VF.ttf", "'wght' ${weight.coerceIn(400, 700)}", "RobotoFlex-Regular.ttf", weight)
    }

    @Synchronized private fun get(key: String, make: () -> Typeface) = cache.getOrPut(key) {
        try { make() } catch (_: Exception) { Typeface.DEFAULT_BOLD }
    }

    private fun build(c: Context, first: String, axes: String, second: String, weight: Int): Typeface {
        val fallbackAxes = "'wght' ${if (second.startsWith("Noto")) weight.coerceIn(400, 700) else weight}"
        if (Build.VERSION.SDK_INT >= 29) {
            fun family(file: String, v: String) =
                FontFamily.Builder(Font.Builder(c.assets, DIR + file).setFontVariationSettings(v).build()).build()
            return Typeface.CustomFallbackBuilder(family(first, axes))
                .addCustomFallback(family(second, fallbackAxes)).setSystemFallback("sans-serif").build()
        }
        if (Build.VERSION.SDK_INT >= 26) return Typeface.Builder(c.assets, DIR + first).setFontVariationSettings(axes).build()
        return Typeface.createFromAsset(c.assets, DIR + first)
    }
}
