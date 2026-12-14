package com.rising.toolmate

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.Drawable
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import androidx.core.content.ContextCompat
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
    private val downloadServiceChannelName = "toolmate/download_service"

    private var initialSharedUrl: String? = null
    private var initialPlayPayload: String? = null
    private var initialFromProgressNotification: Boolean = false
    private var shareMethodChannel: MethodChannel? = null
    private var downloadMethodChannel: MethodChannel? = null
    private var fetchWakeLock: PowerManager.WakeLock? = null

    private val downloadStateReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            val rawJson = intent?.getStringExtra(DownloadKeepAliveService.EXTRA_STATE_JSON) ?: return
            try {
                val map = DownloadKeepAliveService.jsonToMap(org.json.JSONObject(rawJson))
                downloadMethodChannel?.invokeMethod("onDownloadState", map)
            } catch (_: Exception) {
            }
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        handleIntent(intent)
        ContextCompat.registerReceiver(
            this,
            downloadStateReceiver,
            IntentFilter(DownloadKeepAliveService.ACTION_DOWNLOAD_STATE_BROADCAST),
            ContextCompat.RECEIVER_NOT_EXPORTED
        )
        // Never restore a dead Flutter instance from a process kept alive by NLS.
        super.onCreate(null)
        // Clean up any leftover background service asynchronously so Activity.onCreate stays instant.
        Thread { stopLeftoverBackgroundEngine() }.start()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        handleIntent(intent)
        val url = initialSharedUrl
        if (url != null && shareMethodChannel != null) {
            shareMethodChannel?.invokeMethod("onSharedUrlReceived", url)
        }
        val playPayload = initialPlayPayload
        if (playPayload != null && downloadMethodChannel != null) {
            downloadMethodChannel?.invokeMethod("onPlayNotificationTapped", playPayload)
        }
        if (initialFromProgressNotification && downloadMethodChannel != null) {
            initialFromProgressNotification = false
            downloadMethodChannel?.invokeMethod("onProgressNotificationTapped", true)
        }
    }

    override fun onDestroy() {
        releaseFetchWakeLock()
        try {
            unregisterReceiver(downloadStateReceiver)
        } catch (_: Exception) {
        }
        super.onDestroy()
    }

    private fun acquireFetchWakeLock() {
        try {
            if (fetchWakeLock?.isHeld == true) return
            val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
            fetchWakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "toolmate:fetch_wl").apply {
                setReferenceCounted(false)
                acquire(60_000L)
            }
        } catch (_: Exception) {
        }
    }

    private fun releaseFetchWakeLock() {
        try {
            if (fetchWakeLock?.isHeld == true) {
                fetchWakeLock?.release()
            }
        } catch (_: Exception) {
        } finally {
            fetchWakeLock = null
        }
    }

    private fun handleIntent(intent: Intent?) {
        if (intent == null) return
        val playPayload = intent.getStringExtra(DownloadKeepAliveService.EXTRA_PLAY_PAYLOAD)
        if (!playPayload.isNullOrBlank()) {
            initialPlayPayload = playPayload
        }
        if (intent.getBooleanExtra(DownloadKeepAliveService.EXTRA_FROM_PROGRESS_NOTIFICATION, false)) {
            initialFromProgressNotification = true
        }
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

        downloadMethodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, downloadServiceChannelName)
        downloadMethodChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "startDownload" -> {
                    try {
                        val serviceIntent = Intent(this, DownloadKeepAliveService::class.java).apply {
                            action = DownloadKeepAliveService.ACTION_START
                            putExtra(DownloadKeepAliveService.EXTRA_URL, call.argument<String>("url") ?: "")
                            putExtra(DownloadKeepAliveService.EXTRA_SAVE_PATH, call.argument<String>("savePath") ?: "")
                            putExtra(DownloadKeepAliveService.EXTRA_MUSIC_COPY_PATH, call.argument<String>("musicCopyPath"))
                            putExtra(DownloadKeepAliveService.EXTRA_TITLE, call.argument<String>("title") ?: "Downloading Media")
                            putExtra(DownloadKeepAliveService.EXTRA_SOURCE_URL, call.argument<String>("sourceUrl") ?: "")
                            putExtra(DownloadKeepAliveService.EXTRA_THUMBNAIL_URL, call.argument<String>("thumbnailUrl") ?: "")
                            putExtra(DownloadKeepAliveService.EXTRA_MEDIA_TYPE, call.argument<String>("mediaType") ?: "video")
                            putExtra(DownloadKeepAliveService.EXTRA_PLATFORM, call.argument<String>("platform") ?: "Social")
                            putExtra(DownloadKeepAliveService.EXTRA_HEADERS_JSON, call.argument<String>("headersJson") ?: "{}")
                            putExtra(DownloadKeepAliveService.EXTRA_IS_IMAGE, call.argument<Boolean>("isImage") ?: false)
                            putExtra(DownloadKeepAliveService.EXTRA_IS_AUDIO, call.argument<Boolean>("isAudio") ?: false)
                            val totalNum = call.argument<Number>("totalBytes")?.toLong() ?: 0L
                            putExtra(DownloadKeepAliveService.EXTRA_TOTAL_BYTES, totalNum)
                        }
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            ContextCompat.startForegroundService(this, serviceIntent)
                        } else {
                            startService(serviceIntent)
                        }
                        result.success(true)
                    } catch (_: Exception) {
                        result.success(false)
                    }
                }
                "pauseDownload" -> {
                    try {
                        val intent = Intent(this, DownloadKeepAliveService::class.java).apply {
                            action = DownloadKeepAliveService.ACTION_PAUSE
                        }
                        startService(intent)
                        result.success(true)
                    } catch (_: Exception) {
                        result.success(false)
                    }
                }
                "resumeDownload" -> {
                    try {
                        val intent = Intent(this, DownloadKeepAliveService::class.java).apply {
                            action = DownloadKeepAliveService.ACTION_RESUME
                        }
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            ContextCompat.startForegroundService(this, intent)
                        } else {
                            startService(intent)
                        }
                        result.success(true)
                    } catch (_: Exception) {
                        result.success(false)
                    }
                }
                "cancelDownload" -> {
                    try {
                        val intent = Intent(this, DownloadKeepAliveService::class.java).apply {
                            action = DownloadKeepAliveService.ACTION_CANCEL
                        }
                        startService(intent)
                        result.success(true)
                    } catch (_: Exception) {
                        result.success(false)
                    }
                }
                "getDownloadState" -> {
                    result.success(DownloadKeepAliveService.readActiveState(this))
                }
                "consumePendingCompleted" -> {
                    result.success(DownloadKeepAliveService.consumePendingCompleted(this))
                }
                "getInitialPlayPayload" -> {
                    result.success(initialPlayPayload)
                }
                "clearPlayPayload" -> {
                    initialPlayPayload = null
                    result.success(true)
                }
                "consumeProgressNotificationTap" -> {
                    val tapped = initialFromProgressNotification
                    initialFromProgressNotification = false
                    result.success(tapped)
                }
                "acquireFetchWakeLock" -> {
                    acquireFetchWakeLock()
                    result.success(true)
                }
                "releaseFetchWakeLock" -> {
                    releaseFetchWakeLock()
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
