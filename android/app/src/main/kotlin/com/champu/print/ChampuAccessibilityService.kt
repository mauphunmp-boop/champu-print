// android/app/src/main/kotlin/com/champu/print/ChampuAccessibilityService.kt
package com.champu.print

import android.accessibilityservice.AccessibilityService
import android.accessibilityservice.AccessibilityServiceInfo
import android.content.Intent
import android.util.Log
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo

class ChampuAccessibilityService : AccessibilityService() {

    companion object {
        const val TAG = "ChampuA11y"
        const val ACTION_ORDER_DETECTED = "com.champu.print.ORDER_DETECTED"
        const val EXTRA_RAW_TEXT = "raw_text"
        const val EXTRA_SOURCE_APP = "source_app"

        // Package names của các app food
        val FOOD_APP_PACKAGES = mapOf(
            "com.grabtaxi.passenger" to "GrabFood",
            "com.grab.merchant" to "GrabFood Merchant",
            "vn.shopee.food.merchant" to "ShopeeFood",
            "com.shopee.food.merchant" to "ShopeeFood",
            "vn.be.food.merchant" to "BeFood",
            "vn.be.driver" to "BeFood",
            "com.baemin.android" to "Baemin",
            "vn.zalopay.merchant" to "ZaloFood",
        )

        // Các keyword trên màn hình cho thấy đây là trang chi tiết đơn hàng
        val ORDER_DETAIL_KEYWORDS = listOf(
            "chi tiết đơn", "chi tiết món", "order detail",
            "đơn hàng", "món ăn", "tổng", "giá trị",
            "topping", "size", "độ ngọt"
        )

        var isRunning = false
    }

    private var lastDetectedPackage = ""
    private var lastDetectedText = ""
    private var lastBroadcastTime = 0L

    override fun onServiceConnected() {
        super.onServiceConnected()
        isRunning = true
        Log.d(TAG, "Accessibility Service connected")

        val info = serviceInfo ?: AccessibilityServiceInfo()
        info.apply {
            eventTypes = AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED or
                    AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED
            feedbackType = AccessibilityServiceInfo.FEEDBACK_GENERIC
            flags = AccessibilityServiceInfo.FLAG_REPORT_VIEW_IDS or
                    AccessibilityServiceInfo.FLAG_RETRIEVE_INTERACTIVE_WINDOWS
            notificationTimeout = 500
            packageNames = FOOD_APP_PACKAGES.keys.toTypedArray()
        }
        serviceInfo = info
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        val packageName = event?.packageName?.toString() ?: return
        val sourceApp = FOOD_APP_PACKAGES[packageName] ?: return

        // Rate limiting: không xử lý quá 1 lần / 2 giây cho cùng 1 app
        val now = System.currentTimeMillis()
        if (now - lastBroadcastTime < 2000 && packageName == lastDetectedPackage) return

        val rootNode = rootInActiveWindow ?: return
        val allText = extractAllText(rootNode)

        if (allText.isBlank()) return

        // Kiểm tra xem có đang ở trang chi tiết đơn hàng không
        val textLower = allText.lowercase()
        val isOrderPage = ORDER_DETAIL_KEYWORDS.count { keyword ->
            textLower.contains(keyword)
        } >= 2 // Cần ít nhất 2 keyword match

        if (!isOrderPage) return

        // Tránh broadcast lại cùng nội dung
        val textHash = allText.take(200)
        if (textHash == lastDetectedText && packageName == lastDetectedPackage) return

        lastDetectedText = textHash
        lastDetectedPackage = packageName
        lastBroadcastTime = now

        Log.d(TAG, "Order detected from $sourceApp, text length: ${allText.length}")

        // Gửi broadcast đến Flutter
        val intent = Intent(ACTION_ORDER_DETECTED).apply {
            `package` = packageName.split(".").take(3).joinToString(".")
                .let { "com.champu.print" }
            putExtra(EXTRA_RAW_TEXT, allText)
            putExtra(EXTRA_SOURCE_APP, sourceApp)
        }
        sendBroadcast(intent)
    }

    /// Đệ quy lấy toàn bộ text từ accessibility tree
    private fun extractAllText(node: AccessibilityNodeInfo?): String {
        if (node == null) return ""

        val sb = StringBuilder()

        val text = node.text?.toString()
        val desc = node.contentDescription?.toString()

        if (!text.isNullOrBlank()) {
            sb.appendLine(text.trim())
        } else if (!desc.isNullOrBlank() && desc.length < 100) {
            sb.appendLine(desc.trim())
        }

        for (i in 0 until node.childCount) {
            sb.append(extractAllText(node.getChild(i)))
        }

        return sb.toString()
    }

    override fun onInterrupt() {
        isRunning = false
        Log.d(TAG, "Accessibility Service interrupted")
    }

    override fun onDestroy() {
        isRunning = false
        super.onDestroy()
    }
}
