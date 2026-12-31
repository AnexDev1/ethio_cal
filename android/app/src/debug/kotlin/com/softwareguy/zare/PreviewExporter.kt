package com.softwareguy.zare

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import com.softwareguy.zare.calendar.GregDate
import com.softwareguy.zare.calendar.Moment
import com.softwareguy.zare.widget.Entry
import com.softwareguy.zare.widget.Kind
import com.softwareguy.zare.widget.Renderer
import com.softwareguy.zare.widget.Style
import java.io.File
import java.util.Calendar

/** Debug only. Draws every widget to files/previews; see tool/export_previews.sh. */
class PreviewExporter : BroadcastReceiver() {
    override fun onReceive(c: Context, i: Intent) {
        val dir = File(c.filesDir, "previews").apply { deleteRecursively(); mkdirs() }
        val theme = i.getStringExtra("theme"); val w = i.getIntExtra("w", 0); val h = i.getIntExtra("h", 0)
        val store = Store.of(c)
        for (e in Entry.entries) {
            // Meskerem 14, two days before Demera and three before Meskel; the fasting widget shows mid-Lent.
            val (y, m, d) = if (e.kind == Kind.FASTING) Triple(2026, 3, 20) else Triple(2026, 9, 24)
            val now = Moment(Calendar.getInstance(store.zone).apply { clear(); set(y, m - 1, d, 16, 25) }.timeInMillis, store.zone)
            store.withSampleEvent(now.jdn)
            val bmp = Renderer(c, store, e.kind, theme?.let { Style(it) } ?: e.defaultStyle,
                (if (w > 0) w else e.kind.w).toFloat(), (if (h > 0) h else e.kind.h).toFloat(), 2f, now, drawTime = true).render()
            File(dir, "${e.cls.simpleName}.png").outputStream().use { bmp.compress(Bitmap.CompressFormat.PNG, 100, it) }
        }
        File(dir, "done").writeText("ok")
    }
}
