// android/app/src/main/kotlin/com/champu/print/MainActivity.kt
package com.champu.print

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    private val METHOD_CHANNEL = "com.champu.print/accessibility"
    private val EVENT_CHANNEL = "com.champu.print/order_events"

    private var orderEventSink: EventChannel.EventSink? = null
    private var broadcastReceiver: BroadcastReceiver? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Method channel: kiểm tra & mở settings accessibility
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            METHOD_CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "isAccessibilityEnabled" -> {
                    result.success(isAccessibilityServiceEnabled())
                }
                "openAccessibilitySettings" -> {
                    startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
                    result.success(null)
                }
                "isOverlayPermissionGranted" -> {
                    result.success(Settings.canDrawOverlays(this))
                }
                "requestOverlayPermission" -> {
                    val intent = Intent(
                        Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                        android.net.Uri.parse("package:$packageName")
                    )
                    startActivity(intent)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        // Event channel: stream đơn hàng mới detect được
        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            EVENT_CHANNEL
        ).setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                orderEventSink = events
                registerOrderReceiver()
            }

            override fun onCancel(arguments: Any?) {
                orderEventSink = null
                unregisterOrderReceiver()
            }
        })
    }

    private fun isAccessibilityServiceEnabled(): Boolean {
        val service = "$packageName/${ChampuAccessibilityService::class.java.canonicalName}"
        val enabledServices = Settings.Secure.getString(
            contentResolver,
            Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
        ) ?: return false
        return enabledServices.contains(service)
    }

    private fun registerOrderReceiver() {
        broadcastReceiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                val rawText = intent?.getStringExtra(ChampuAccessibilityService.EXTRA_RAW_TEXT) ?: return
                val sourceApp = intent.getStringExtra(ChampuAccessibilityService.EXTRA_SOURCE_APP) ?: "Unknown"

                val data = mapOf(
                    "rawText" to rawText,
                    "sourceApp" to sourceApp,
                    "timestamp" to System.currentTimeMillis()
                )
                runOnUiThread {
                    orderEventSink?.success(data)
                }
            }
        }

        val filter = IntentFilter(ChampuAccessibilityService.ACTION_ORDER_DETECTED)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(broadcastReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            registerReceiver(broadcastReceiver, filter)
        }
    }

    private fun unregisterOrderReceiver() {
        broadcastReceiver?.let {
            try { unregisterReceiver(it) } catch (e: Exception) {}
        }
        broadcastReceiver = null
    }

    override fun onDestroy() {
        unregisterOrderReceiver()
        super.onDestroy()
    }
}
