package com.softwareguy.zare

import android.appwidget.AppWidgetManager
import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

open class MainActivity : FlutterActivity() {
    protected open val configId: Int? get() = null
    private var bridge: Bridge? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        bridge = Bridge(this, flutterEngine, configId)
    }

    override fun onStart() {
        super.onStart()
        AppIcon.inUse = true
    }

    override fun onStop() {
        super.onStop()
        AppIcon.inUse = false
        val c = applicationContext
        Thread { AppIcon.update(c) }.start()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        intent.getStringExtra("route")?.let { bridge?.channel?.invokeMethod("open", it) }
    }

    override fun onRequestPermissionsResult(code: Int, permissions: Array<String>, grants: IntArray) {
        super.onRequestPermissionsResult(code, permissions, grants)
        bridge?.onPermissionResult(code, grants)
    }
}

/** Opened by the launcher's "edit widget" button. Shows only the style editor. */
class WidgetConfigActivity : MainActivity() {
    override val configId: Int?
        get() = intent?.getIntExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, 0)?.takeIf { it != 0 }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Backing out of editing must not remove the widget.
        configId?.let { setResult(RESULT_OK, Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, it)) }
    }

    override fun getInitialRoute() = "/widget-config"
}
