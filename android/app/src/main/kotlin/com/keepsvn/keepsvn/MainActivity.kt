package com.keepsvn.keepsvn

import android.content.ComponentName
import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "com.keepsvn.keepsvn/app_icon"
    }

    private val iconKeys = listOf(
        "default", "black", "monochrome", "chrome", "ember", "gold", "rose",
        "ocean", "sky", "mint", "forest", "violet", "midnight"
    )

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "currentIcon" -> result.success(currentIcon())
                    "setIcon" -> {
                        val key = call.argument<String>("key") ?: "default"
                        result.success(applyIcon(key))
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun componentFor(key: String): ComponentName {
        val className = if (key == "default") {
            MainActivity::class.java.name
        } else {
            "$packageName.Logo${key.replaceFirstChar { it.uppercase() }}"
        }
        return ComponentName(this, className)
    }

    private fun applyIcon(key: String): Boolean {
        val selected = if (iconKeys.contains(key)) key else "default"
        val pm = packageManager
        for (candidate in iconKeys) {
            val state = if (candidate == selected) {
                PackageManager.COMPONENT_ENABLED_STATE_ENABLED
            } else {
                PackageManager.COMPONENT_ENABLED_STATE_DISABLED
            }
            pm.setComponentEnabledSetting(
                componentFor(candidate),
                state,
                PackageManager.DONT_KILL_APP
            )
        }
        return true
    }

    private fun currentIcon(): String {
        val pm = packageManager
        for (candidate in iconKeys) {
            val state = pm.getComponentEnabledSetting(componentFor(candidate))
            if (state == PackageManager.COMPONENT_ENABLED_STATE_ENABLED ||
                (candidate == "default" &&
                    state == PackageManager.COMPONENT_ENABLED_STATE_DEFAULT)
            ) {
                return candidate
            }
        }
        return "default"
    }
}
