package com.rising.toolmate

import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.Drawable
import android.net.Uri
import android.os.Bundle
import id.flutter.flutter_background_service.BackgroundService
import id.flutter.flutter_background_service.Config
import id.flutter.flutter_background_service.WatchdogReceiver
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream

class MainActivity : FlutterActivity() {
    private val channelName = "toolmate/app_info"
    private val shareChannelName = "toolmate/share_intent"

    private var initialSharedUrl: String? = null
    private var shareMethodChannel: MethodChannel? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        // Kill leftover FGS BEFORE the UI FlutterEngine starts.
        stopLeftoverBackgroundEngine()
        handleIntent(intent)
        // Never restore a dead Flutter instance from a process kept alive by NLS.
        super.onCreate(null)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        handleIntent(intent)
        val url = initialSharedUrl
        if (url != null && shareMethodChannel != null) {
            shareMethodChannel?.invokeMethod("onSharedUrlReceived", url)
        }
    }

    private fun handleIntent(intent: Intent?) {
        if (intent == null) return
        val action = intent.action
        val type = intent.type
        if (Intent.ACTION_SEND == action && type != null && type.startsWith("text/")) {
            val sharedText = intent.getStringExtra(Intent.EXTRA_TEXT)
            if (!sharedText.isNullOrBlank()) {
                initialSharedUrl = extractUrl(sharedText) ?: sharedText
            }
        }
    }

    private fun extractUrl(text: String): String? {
        val pattern = java.util.regex.Pattern.compile("https?://\\S+")
        val matcher = pattern.matcher(text)
        return if (matcher.find()) {
            matcher.group(0)
        } else {
            null
        }
    }

    override fun shouldDestroyEngineWithHost(): Boolean = true

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getAppIcon" -> {
                        val packageName = call.argument<String>("packageName")
                        if (packageName.isNullOrBlank()) {
                            result.success(null)
                        } else {
                            result.success(loadAppIcon(packageName))
                        }
                    }
                    "openUrl" -> {
                        val rawUrl = call.argument<String>("url")
                        result.success(openExternalUrl(rawUrl))
                    }
                    else -> result.notImplemented()
                }
            }

        shareMethodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, shareChannelName)
        shareMethodChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "getInitialSharedUrl" -> {
                    val url = initialSharedUrl
                    result.success(url)
                }
                "clearSharedUrl" -> {
                    initialSharedUrl = null
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun openExternalUrl(rawUrl: String?): Boolean {
        val cleaned = rawUrl?.trim().orEmpty()
        if (cleaned.isEmpty()) return false
        return try {
            val intent = Intent(Intent.ACTION_VIEW, Uri.parse(cleaned)).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun stopLeftoverBackgroundEngine() {
        try {
            Config(applicationContext).apply {
                setManuallyStopped(true)
                setAutoStartOnBoot(false)
            }
            WatchdogReceiver.remove(applicationContext)
            stopService(Intent(this, BackgroundService::class.java))
        } catch (_: Exception) {
        }
    }

    private fun loadAppIcon(packageName: String): ByteArray? {
        return try {
            drawableToPng(packageManager.getApplicationIcon(packageName))
        } catch (_: Exception) {
            null
        }
    }

    private fun drawableToPng(drawable: Drawable): ByteArray? {
        val src = if (drawable is BitmapDrawable && drawable.bitmap != null) {
            drawable.bitmap
        } else {
            val w = (if (drawable.intrinsicWidth > 0) drawable.intrinsicWidth else 96)
                .coerceAtMost(192)
            val h = (if (drawable.intrinsicHeight > 0) drawable.intrinsicHeight else 96)
                .coerceAtMost(192)
            val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(bmp)
            drawable.setBounds(0, 0, canvas.width, canvas.height)
            drawable.draw(canvas)
            bmp
        }
        val scaled = if (src.width > 192 || src.height > 192) {
            Bitmap.createScaledBitmap(src, 192, 192, true)
        } else {
            src
        }
        val out = ByteArrayOutputStream()
        scaled.compress(Bitmap.CompressFormat.PNG, 90, out)
        return out.toByteArray()
    }
}
