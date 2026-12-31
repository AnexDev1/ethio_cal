package com.softwareguy.zare

import android.Manifest
import android.app.Activity
import android.app.NotificationManager
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.net.Uri
import android.os.Build
import android.provider.Settings
import com.softwareguy.zare.calendar.Moment
import com.softwareguy.zare.reminder.Reminders
import com.softwareguy.zare.widget.BaseWidget
import com.softwareguy.zare.widget.Entry
import com.softwareguy.zare.widget.Kind
import com.softwareguy.zare.widget.Renderer
import com.softwareguy.zare.widget.Style
import com.softwareguy.zare.widget.Ticker
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.util.concurrent.Executors

/** Everything the Flutter app asks of Android. */
class Bridge(private val activity: Activity, engine: FlutterEngine, private val configId: Int? = null) {
    private val worker = Executors.newSingleThreadExecutor()
    val channel = MethodChannel(engine.dartExecutor.binaryMessenger, "zare/native").apply { setMethodCallHandler(::handle) }
    private var permission: MethodChannel.Result? = null

    private fun <T> background(result: MethodChannel.Result, work: () -> T) = worker.execute {
        try { val r = work(); activity.runOnUiThread { result.success(if (r is Unit) null else r) } }
        catch (e: Exception) { android.util.Log.e("Bridge", "call failed", e); activity.runOnUiThread { result.error("native", e.message, null) } }
    }

    private fun handle(call: MethodCall, result: MethodChannel.Result) {
        val c = activity.applicationContext
        when (call.method) {
            "initialRoute" -> result.success(activity.intent?.getStringExtra("route").also { activity.intent?.removeExtra("route") })
            "sync" -> background(result) {
                Store.of(c).saveState(call.arguments as String)
                BaseWidget.updateAll(c); Ticker.schedule(c); Reminders.schedule(c); Reminders.refreshStatusDate(c)
                worker.execute { BaseWidget.publishPreviews(c) }
            }
            "catalog" -> result.success(Entry.entries.map { mapOf("id" to it.cls.simpleName, "kind" to it.kind.name, "theme" to it.theme, "w" to it.kind.w, "h" to it.kind.h) })
            "preview" -> background(result) {
                val e = Entry.ofName(call.argument("id")!!)!!
                val w = (call.argument<Number>("w") ?: e.kind.w).toFloat(); val h = (call.argument<Number>("h") ?: e.kind.h).toFloat()
                val scale = (call.argument<Number>("scale") ?: 2).toFloat()
                val store = Store.of(c)
                // Until there is a countdown of their own, show what one looks like.
                if (e.kind == Kind.EVENT && BaseWidget.placed(c).none { it.first == e }) store.withSampleEvent(Moment(System.currentTimeMillis(), store.zone).jdn)
                val bmp = Renderer(c, store, e.kind, Style.parse(call.argument("style"), e.defaultStyle), w, h, scale, drawTime = true).render()
                ByteArrayOutputStream().also { bmp.compress(Bitmap.CompressFormat.PNG, 100, it); bmp.recycle() }.toByteArray()
            }
            "pin" -> {
                val e = Entry.ofName(call.argument("id")!!)!!; val m = AppWidgetManager.getInstance(c)
                val ok = Build.VERSION.SDK_INT >= 26 && m.isRequestPinAppWidgetSupported
                if (ok) {
                    call.argument<String>("style")?.let { Store.of(c).setPending(e.cls.simpleName, it) }
                    m.requestPinAppWidget(ComponentName(c, e.cls), null, null)
                }
                result.success(ok)
            }
            "placed" -> result.success(BaseWidget.placed(c).map { (e, id) -> mapOf("widgetId" to id, "id" to e.cls.simpleName, "style" to Store.of(c).style(id)) })
            "setStyle" -> background(result) {
                val id = call.argument<Int>("widgetId")!!; val store = Store.of(c)
                store.saveStyle(id, call.argument("style")!!)
                BaseWidget.placed(c).firstOrNull { it.second == id }?.let { BaseWidget.draw(c, AppWidgetManager.getInstance(c), id, it.first, store) }
            }
            "configTarget" -> result.success(configId?.let { id ->
                BaseWidget.placed(c).firstOrNull { it.second == id }?.let { mapOf("widgetId" to id, "id" to it.first.cls.simpleName, "style" to Store.of(c).style(id)) }
            })
            "configDone" -> {
                configId?.let { activity.setResult(Activity.RESULT_OK, Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, it)) }
                activity.finish(); result.success(null)
            }
            "notificationsAllowed" -> result.success(activity.getSystemService(NotificationManager::class.java).areNotificationsEnabled())
            "requestNotifications" -> when {
                activity.getSystemService(NotificationManager::class.java).areNotificationsEnabled() -> result.success(true)
                Build.VERSION.SDK_INT >= 33 && activity.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED -> {
                    permission?.success(false); permission = result
                    activity.requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 41)
                }
                else -> result.success(false)
            }
            "openNotificationSettings" -> {
                val i = if (Build.VERSION.SDK_INT >= 26) Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(Settings.EXTRA_APP_PACKAGE, c.packageName)
                else Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:${c.packageName}"))
                activity.startActivity(i); result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    fun onPermissionResult(code: Int, grants: IntArray) {
        if (code == 41) { permission?.success(grants.firstOrNull() == PackageManager.PERMISSION_GRANTED); permission = null }
    }
}
