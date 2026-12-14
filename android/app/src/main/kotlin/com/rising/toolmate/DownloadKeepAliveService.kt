package com.rising.toolmate

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.MediaScannerConnection
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import androidx.core.app.NotificationCompat
import androidx.core.app.ServiceCompat
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.io.FileOutputStream
import java.net.HttpURLConnection
import java.net.URL
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Native Android foreground download service.
 *
 * Runs the HTTP streaming download on a background thread so that:
 * - Minimizing OR swiping the app from Recents does NOT interrupt the download.
 * - Notification Pause, Resume, and Cancel buttons work natively via PendingIntent
 *   even when MainActivity / FlutterEngine is destroyed.
 * - Completed downloads are indexed via MediaScannerConnection, persisted to
 *   SharedPreferences for Hive sync, and show a "Play" notification.
 */
class DownloadKeepAliveService : Service() {

    private var wakeLock: PowerManager.WakeLock? = null
    private val mainHandler = Handler(Looper.getMainLooper())

    @Volatile
    private var activeThread: Thread? = null
    @Volatile
    private var activeConnection: HttpURLConnection? = null
    @Volatile
    private var activeWorkerId: Long = 0L
    private val pauseRequested = AtomicBoolean(false)
    private val cancelRequested = AtomicBoolean(false)

    // Current active download parameters (kept for Pause -> Resume)
    private var currentUrl: String = ""
    private var currentSavePath: String = ""
    private var currentMusicCopyPath: String? = null
    private var currentTitle: String = "Downloading Media"
    private var currentSourceUrl: String = ""
    private var currentThumbnailUrl: String = ""
    private var currentMediaType: String = "video"
    private var currentPlatform: String = "Social"
    private var currentHeadersJson: String = "{}"
    private var currentIsImage: Boolean = false
    private var currentIsAudio: Boolean = false
    private var currentKnownTotal: Long = 0L

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        ensureChannels()

        when (intent?.action) {
            ACTION_START -> {
                val url = intent.getStringExtra(EXTRA_URL).orEmpty()
                val savePath = intent.getStringExtra(EXTRA_SAVE_PATH).orEmpty()
                if (url.isBlank() || savePath.isBlank()) {
                    stopSelfCleanly()
                    return START_NOT_STICKY
                }
                currentUrl = url
                currentSavePath = savePath
                currentMusicCopyPath = intent.getStringExtra(EXTRA_MUSIC_COPY_PATH)
                currentTitle = intent.getStringExtra(EXTRA_TITLE) ?: "Downloading Media"
                currentSourceUrl = intent.getStringExtra(EXTRA_SOURCE_URL).orEmpty()
                currentThumbnailUrl = intent.getStringExtra(EXTRA_THUMBNAIL_URL).orEmpty()
                currentMediaType = intent.getStringExtra(EXTRA_MEDIA_TYPE) ?: "video"
                currentPlatform = intent.getStringExtra(EXTRA_PLATFORM) ?: "Social"
                currentHeadersJson = intent.getStringExtra(EXTRA_HEADERS_JSON) ?: "{}"
                currentIsImage = intent.getBooleanExtra(EXTRA_IS_IMAGE, false)
                currentIsAudio = intent.getBooleanExtra(EXTRA_IS_AUDIO, false)
                currentKnownTotal = intent.getLongExtra(EXTRA_TOTAL_BYTES, 0L)

                startForegroundProgress(
                    title = currentTitle,
                    body = "Connecting to server...",
                    progressPercent = 0,
                    indeterminate = currentKnownTotal <= 0L
                )
                beginDownloadWorker(isResume = false)
            }

            ACTION_PAUSE -> {
                handlePause()
            }

            ACTION_RESUME -> {
                if (currentUrl.isBlank() || currentSavePath.isBlank()) {
                    restoreParamsFromActiveState()
                }
                if (currentUrl.isNotBlank() && currentSavePath.isNotBlank()) {
                    val existing = File(currentSavePath).let { if (it.exists()) it.length() else 0L }
                    val pct = if (currentKnownTotal > 0L) ((existing * 100) / currentKnownTotal).toInt().coerceIn(0, 100) else 0
                    startForegroundProgress(
                        title = currentTitle,
                        body = "Resuming download...",
                        progressPercent = pct,
                        indeterminate = currentKnownTotal <= 0L
                    )
                    emitState(
                        status = "downloading",
                        received = existing,
                        total = currentKnownTotal,
                        speedMBps = 0.0,
                        statusText = "Resuming download..."
                    )
                    beginDownloadWorker(isResume = true)
                }
            }

            ACTION_CANCEL -> {
                handleCancel()
            }

            ACTION_STOP -> {
                stopSelfCleanly()
            }
        }

        return START_NOT_STICKY
    }

    override fun onDestroy() {
        releaseWakeLock()
        super.onDestroy()
    }

    private fun handlePause() {
        pauseRequested.set(true)
        cancelRequested.set(false)
        activeWorkerId++
        val connToClose = activeConnection
        activeConnection = null
        activeThread?.interrupt()
        if (connToClose != null) {
            Thread {
                try {
                    connToClose.disconnect()
                } catch (_: Exception) {
                }
            }.start()
        }

        val existing = File(currentSavePath).let { if (it.exists()) it.length() else 0L }
        val pct = if (currentKnownTotal > 0L) {
            ((existing * 100) / currentKnownTotal).toInt().coerceIn(0, 100)
        } else {
            0
        }
        val sizeStr = if (currentKnownTotal > 0L) {
            "${formatBytes(existing)} / ${formatBytes(currentKnownTotal)}"
        } else {
            formatBytes(existing)
        }

        releaseWakeLock()
        ServiceCompat.stopForeground(this, ServiceCompat.STOP_FOREGROUND_DETACH)
        postPausedNotification(
            title = currentTitle,
            body = "$pct% • $sizeStr — Tap Resume",
            progressPercent = pct
        )

        emitState(
            status = "paused",
            received = existing,
            total = currentKnownTotal,
            speedMBps = 0.0,
            statusText = "Paused"
        )
    }

    private fun handleCancel() {
        cancelRequested.set(true)
        pauseRequested.set(false)
        activeWorkerId++
        val connToClose = activeConnection
        activeConnection = null
        activeThread?.interrupt()
        if (connToClose != null) {
            Thread {
                try {
                    connToClose.disconnect()
                } catch (_: Exception) {
                }
            }.start()
        }

        if (currentSavePath.isNotBlank()) {
            try {
                File(currentSavePath).delete()
            } catch (_: Exception) {
            }
        }
        emitState(
            status = "cancelled",
            received = 0L,
            total = 0L,
            speedMBps = 0.0,
            statusText = "Cancelled"
        )
        stopSelfCleanly()
    }

    private fun beginDownloadWorker(isResume: Boolean, retryCount: Int = 0) {
        pauseRequested.set(false)
        cancelRequested.set(false)
        acquireWakeLock()

        val myWorkerId = ++activeWorkerId
        activeThread?.interrupt()

        val worker = Thread {
            var connection: HttpURLConnection? = null
            try {
                val outFile = File(currentSavePath)
                outFile.parentFile?.mkdirs()

                val existingBytes = if (isResume && outFile.exists()) outFile.length() else 0L
                val sendZeroRange = existingBytes == 0L && currentKnownTotal <= 0L
                var targetUrl = currentUrl
                var redirects = 0
                while (redirects < 5) {
                    val urlObj = URL(targetUrl)
                    val conn = (urlObj.openConnection() as HttpURLConnection).apply {
                        instanceFollowRedirects = false
                        connectTimeout = 25_000
                        readTimeout = 60_000
                        setRequestProperty("Accept-Encoding", "identity")
                        applyHeadersJson(this, currentHeadersJson)
                        if (existingBytes > 0L) {
                            setRequestProperty("Range", "bytes=$existingBytes-")
                        } else if (sendZeroRange) {
                            setRequestProperty("Range", "bytes=0-")
                        }
                    }
                    val code = conn.responseCode
                    if (code in 300..399) {
                        val next = conn.getHeaderField("Location")
                        conn.disconnect()
                        if (next.isNullOrBlank()) {
                            throw IllegalStateException("Redirect without Location ($code)")
                        }
                        targetUrl = URL(urlObj, next).toString()
                        redirects++
                        continue
                    }
                    if ((code == 416 || code == 400) && sendZeroRange) {
                        conn.disconnect()
                        val plainConn = (urlObj.openConnection() as HttpURLConnection).apply {
                            instanceFollowRedirects = true
                            connectTimeout = 25_000
                            readTimeout = 60_000
                            setRequestProperty("Accept-Encoding", "identity")
                            applyHeadersJson(this, currentHeadersJson)
                        }
                        connection = plainConn
                        activeConnection = plainConn
                        break
                    }
                    connection = conn
                    activeConnection = conn
                    break
                }

                if (myWorkerId != activeWorkerId || pauseRequested.get() || cancelRequested.get()) {
                    return@Thread
                }

                val conn = connection ?: throw IllegalStateException("Too many redirects")
                val statusCode = conn.responseCode
                if (statusCode >= 400) {
                    if (myWorkerId == activeWorkerId) {
                        emitState(
                            status = "error",
                            received = existingBytes,
                            total = currentKnownTotal,
                            speedMBps = 0.0,
                            statusText = "HTTP $statusCode",
                            errorCode = statusCode
                        )
                        stopSelfCleanly()
                    }
                    return@Thread
                }

                val isPartial = statusCode == 206 && existingBytes > 0L
                var received = if (isPartial) existingBytes else 0L
                val headerLen = conn.getHeaderField("Content-Length")?.toLongOrNull()
                    ?: conn.getHeaderField("Estimated-Content-Length")?.toLongOrNull()
                    ?: conn.getHeaderField("X-Content-Length")?.toLongOrNull()
                    ?: conn.contentLengthLong
                val contentLength = if (headerLen > 0L) headerLen else 0L
                val rangeTotal = parseContentRangeTotal(conn.getHeaderField("Content-Range"))
                val clenParam = Uri.parse(targetUrl).getQueryParameter("clen")?.toLongOrNull()
                    ?: Regex("[?&/]clen[=/](\\d+)").find(targetUrl)?.groupValues?.getOrNull(1)?.toLongOrNull()
                    ?: Regex("[?&/]clen[=/](\\d+)").find(currentUrl)?.groupValues?.getOrNull(1)?.toLongOrNull()
                val total = rangeTotal
                    ?: if (isPartial) {
                        if (contentLength > 0L) existingBytes + contentLength else currentKnownTotal
                    } else {
                        when {
                            contentLength > 0L -> contentLength
                            currentKnownTotal > 0L -> currentKnownTotal
                            clenParam != null && clenParam > 0L -> clenParam
                            else -> 0L
                        }
                    }
                if (total > 0L) currentKnownTotal = total

                if (myWorkerId == activeWorkerId) {
                    val initPct = if (total > 0L) ((received * 100) / total).toInt().coerceIn(0, 100) else 0
                    val initSizeStr = if (total > 0L) "${formatBytes(received)} / ${formatBytes(total)}" else formatBytes(received)
                    updateProgressNotification(
                        title = currentTitle,
                        body = if (total > 0L) "$initPct% • $initSizeStr" else "Downloading • $initSizeStr",
                        progressPercent = initPct,
                        indeterminate = total <= 0L
                    )
                    emitState(
                        status = "downloading",
                        received = received,
                        total = total,
                        speedMBps = 0.0,
                        statusText = if (currentIsAudio) "Downloading audio track..." else "Downloading media..."
                    )
                }

                val contentType = conn.contentType
                val input = conn.inputStream
                val fos = FileOutputStream(outFile, isPartial)
                val buffer = ByteArray(16 * 1024)
                var lastTick = System.currentTimeMillis()
                var lastNotifTick = lastTick
                var lastBytes = received
                var speedMBps = 0.0

                fos.use { output ->
                    input.use { stream ->
                        while (true) {
                            if (myWorkerId != activeWorkerId || pauseRequested.get() || cancelRequested.get() || Thread.currentThread().isInterrupted) {
                                break
                            }
                            val read = stream.read(buffer)
                            if (read == -1) break
                            if (myWorkerId != activeWorkerId || pauseRequested.get() || cancelRequested.get()) {
                                break
                            }
                            output.write(buffer, 0, read)
                            received += read

                            val now = System.currentTimeMillis()
                            val elapsedMs = now - lastTick
                            if (elapsedMs >= 350L) {
                                val delta = received - lastBytes
                                speedMBps = (delta / (1024.0 * 1024.0)) / (elapsedMs / 1000.0)
                                lastTick = now
                                lastBytes = received
                                if (myWorkerId == activeWorkerId) {
                                    emitState(
                                        status = "downloading",
                                        received = received,
                                        total = total,
                                        speedMBps = speedMBps,
                                        statusText = if (currentIsAudio) "Downloading audio track..." else "Downloading media..."
                                    )
                                }
                            }

                            if (now - lastNotifTick >= 550L && myWorkerId == activeWorkerId) {
                                lastNotifTick = now
                                val pct = if (total > 0L) {
                                    if (received >= total) 99 else ((received * 100) / total).toInt().coerceIn(0, 99)
                                } else 0
                                val speedStr = if (speedMBps > 0.05) " • ${String.format("%.1f", speedMBps)} MB/s" else ""
                                val sizeStr = if (total > 0L) "${formatBytes(received)} / ${formatBytes(total)}" else formatBytes(received)
                                updateProgressNotification(
                                    title = currentTitle,
                                    body = if (total > 0L) "$pct% • $sizeStr$speedStr" else "Downloading • $sizeStr$speedStr",
                                    progressPercent = pct,
                                    indeterminate = total <= 0L
                                )
                            }
                        }
                    }
                }

                if (myWorkerId != activeWorkerId || pauseRequested.get() || cancelRequested.get()) {
                    return@Thread
                }

                var finalPath = outFile.absolutePath
                if (currentIsImage) {
                    val ctExt = imageExtensionFromContentType(contentType)
                    if (ctExt != null) {
                        val currentExt = outFile.extension.lowercase()
                        val sameJpeg = currentExt == "jpeg" && ctExt == "jpg"
                        if (!sameJpeg && currentExt != ctExt) {
                            val renamed = File(outFile.parentFile, "${outFile.nameWithoutExtension}.$ctExt")
                            if (outFile.renameTo(renamed)) {
                                finalPath = renamed.absolutePath
                            }
                        }
                    }
                }

                if (currentIsAudio && !currentMusicCopyPath.isNullOrBlank()) {
                    try {
                        val musicFile = File(currentMusicCopyPath!!)
                        musicFile.parentFile?.mkdirs()
                        File(finalPath).copyTo(musicFile, overwrite = true)
                    } catch (_: Exception) {
                    }
                }

                MediaScannerConnection.scanFile(
                    applicationContext,
                    arrayOf(finalPath),
                    null,
                    null
                )

                val completedJson = JSONObject().apply {
                    put("savePath", finalPath)
                    put("title", currentTitle)
                    put("url", currentSourceUrl)
                    put("thumbnailUrl", currentThumbnailUrl)
                    put("mediaType", currentMediaType)
                    put("platform", currentPlatform)
                    put("downloadDateMs", System.currentTimeMillis())
                }

                persistPendingCompleted(applicationContext, completedJson)
                postCompletedNotification(completedJson)
                emitState(
                    status = "completed",
                    received = received,
                    total = if (total > 0L) total else received,
                    speedMBps = 0.0,
                    statusText = "Download Complete",
                    finalPath = finalPath,
                    completedJson = completedJson.toString()
                )
                stopSelfCleanly()
            } catch (e: Exception) {
                if (myWorkerId != activeWorkerId || pauseRequested.get() || cancelRequested.get()) {
                    return@Thread
                }
                val existing = File(currentSavePath).let { if (it.exists()) it.length() else 0L }
                if (retryCount < 5) {
                    val attempt = retryCount + 1
                    val pct = if (currentKnownTotal > 0L) {
                        ((existing * 100) / currentKnownTotal).toInt().coerceIn(0, 100)
                    } else 0
                    updateProgressNotification(
                        title = currentTitle,
                        body = "Reconnecting ($attempt/5) • ${formatBytes(existing)}",
                        progressPercent = pct,
                        indeterminate = currentKnownTotal <= 0L
                    )
                    emitState(
                        status = "downloading",
                        received = existing,
                        total = currentKnownTotal,
                        speedMBps = 0.0,
                        statusText = "Reconnecting ($attempt/5)..."
                    )
                    try {
                        Thread.sleep(2000L)
                    } catch (_: InterruptedException) {
                        return@Thread
                    }
                    if (myWorkerId == activeWorkerId && !pauseRequested.get() && !cancelRequested.get()) {
                        beginDownloadWorker(isResume = existing > 0L, retryCount = attempt)
                    }
                    return@Thread
                }

                if (existing > 0L) {
                    val pct = if (currentKnownTotal > 0L) {
                        ((existing * 100) / currentKnownTotal).toInt().coerceIn(0, 100)
                    } else 0
                    releaseWakeLock()
                    ServiceCompat.stopForeground(this, ServiceCompat.STOP_FOREGROUND_DETACH)
                    postPausedNotification(
                        title = currentTitle,
                        body = "Connection lost at ${formatBytes(existing)} — Tap Resume",
                        progressPercent = pct
                    )
                    emitState(
                        status = "paused",
                        received = existing,
                        total = currentKnownTotal,
                        speedMBps = 0.0,
                        statusText = "Paused (Network lost — Tap Resume)"
                    )
                    return@Thread
                }

                emitState(
                    status = "error",
                    received = 0L,
                    total = currentKnownTotal,
                    speedMBps = 0.0,
                    statusText = e.message ?: "Network error",
                    errorCode = -1
                )
                stopSelfCleanly()
            } finally {
                try {
                    connection?.disconnect()
                } catch (_: Exception) {
                }
            }
        }
        activeThread = worker
        worker.start()
    }

    private fun startForegroundProgress(
        title: String,
        body: String,
        progressPercent: Int,
        indeterminate: Boolean
    ) {
        val notification = buildProgressNotification(
            title = title,
            body = body,
            progressPercent = progressPercent,
            indeterminate = indeterminate,
            paused = false
        )
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            ServiceCompat.startForeground(
                this,
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    private fun updateProgressNotification(
        title: String,
        body: String,
        progressPercent: Int,
        indeterminate: Boolean
    ) {
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        manager.notify(
            NOTIFICATION_ID,
            buildProgressNotification(
                title = title,
                body = body,
                progressPercent = progressPercent,
                indeterminate = indeterminate,
                paused = false
            )
        )
    }

    private fun postPausedNotification(
        title: String,
        body: String,
        progressPercent: Int
    ) {
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        manager.notify(
            NOTIFICATION_ID,
            buildProgressNotification(
                title = "Paused • $title",
                body = body,
                progressPercent = progressPercent,
                indeterminate = false,
                paused = true
            )
        )
    }

    private fun buildProgressNotification(
        title: String,
        body: String,
        progressPercent: Int,
        indeterminate: Boolean,
        paused: Boolean
    ): android.app.Notification {
        val openIntent = Intent(this, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            putExtra(EXTRA_FROM_PROGRESS_NOTIFICATION, true)
        }
        val contentPending = PendingIntent.getActivity(
            this,
            0,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val primaryIntent = Intent(this, DownloadKeepAliveService::class.java).apply {
            action = if (paused) ACTION_RESUME else ACTION_PAUSE
        }
        val primaryPending = PendingIntent.getService(
            this,
            if (paused) 2 else 1,
            primaryIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val cancelIntent = Intent(this, DownloadKeepAliveService::class.java).apply {
            action = ACTION_CANCEL
        }
        val cancelPending = PendingIntent.getService(
            this,
            3,
            cancelIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.mipmap.launcher_icon)
            .setContentTitle(title)
            .setContentText(body)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setSilent(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setCategory(NotificationCompat.CATEGORY_PROGRESS)
            .setProgress(100, progressPercent.coerceIn(0, 100), indeterminate)
            .apply {
                if (contentPending != null) setContentIntent(contentPending)
            }
            .addAction(0, if (paused) "Resume" else "Pause", primaryPending)
            .addAction(0, "Cancel", cancelPending)
            .build()
    }

    private fun postCompletedNotification(completedJson: JSONObject) {
        val payloadStr = completedJson.toString()
        val isImage = completedJson.optString("mediaType") == "image" ||
            completedJson.optString("mediaType") == "gif"
        val actionLabel = if (isImage) "View" else "Play"

        val playIntent = Intent(this, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_NEW_TASK)
            putExtra(EXTRA_PLAY_PAYLOAD, payloadStr)
        }
        val playPending = PendingIntent.getActivity(
            this,
            4,
            playIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val notification = NotificationCompat.Builder(this, COMPLETE_CHANNEL_ID)
            .setSmallIcon(R.mipmap.launcher_icon)
            .setContentTitle("Download Complete")
            .setContentText(completedJson.optString("title", "Downloaded Media"))
            .setAutoCancel(true)
            .setOngoing(false)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setCategory(NotificationCompat.CATEGORY_STATUS)
            .setContentIntent(playPending)
            .addAction(0, actionLabel, playPending)
            .build()

        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        manager.notify(COMPLETE_NOTIFICATION_ID, notification)
    }

    private fun stopSelfCleanly() {
        releaseWakeLock()
        try {
            val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            manager.cancel(NOTIFICATION_ID)
        } catch (_: Exception) {
        }
        ServiceCompat.stopForeground(this, ServiceCompat.STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    private fun ensureChannels() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (manager.getNotificationChannel(CHANNEL_ID) == null) {
                val progressChannel = NotificationChannel(
                    CHANNEL_ID,
                    "Media Downloads",
                    NotificationManager.IMPORTANCE_LOW
                ).apply {
                    description = "Shows active media download progress and controls"
                    setShowBadge(false)
                }
                manager.createNotificationChannel(progressChannel)
            }
            if (manager.getNotificationChannel(COMPLETE_CHANNEL_ID) == null) {
                val completeChannel = NotificationChannel(
                    COMPLETE_CHANNEL_ID,
                    "Completed Downloads",
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "Notifies when a media download is ready to play"
                }
                manager.createNotificationChannel(completeChannel)
            }
        }
    }

    private fun emitState(
        status: String,
        received: Long,
        total: Long,
        speedMBps: Double,
        statusText: String,
        finalPath: String? = null,
        errorCode: Int? = null,
        completedJson: String? = null
    ) {
        val stateJson = JSONObject().apply {
            put("status", status)
            put("received", received)
            put("total", total)
            put("speedMBps", speedMBps)
            put("statusText", statusText)
            put("title", currentTitle)
            put("savePath", finalPath ?: currentSavePath)
            put("url", currentUrl)
            put("musicCopyPath", currentMusicCopyPath)
            put("sourceUrl", currentSourceUrl)
            put("thumbnailUrl", currentThumbnailUrl)
            put("mediaType", currentMediaType)
            put("platform", currentPlatform)
            put("headersJson", currentHeadersJson)
            put("isImage", currentIsImage)
            put("isAudio", currentIsAudio)
            put("knownTotal", currentKnownTotal)
            if (errorCode != null) put("errorCode", errorCode)
            if (completedJson != null) put("completedJson", completedJson)
        }

        try {
            val stateFile = File(filesDir, ACTIVE_STATE_FILE)
            if (status == "completed" || status == "cancelled" || status == "error") {
                if (stateFile.exists()) stateFile.delete()
            } else {
                stateFile.writeText(stateJson.toString())
            }
        } catch (_: Exception) {
        }

        val broadcast = Intent(ACTION_DOWNLOAD_STATE_BROADCAST).apply {
            setPackage(packageName)
            putExtra(EXTRA_STATE_JSON, stateJson.toString())
        }
        sendBroadcast(broadcast)
    }

    private fun restoreParamsFromActiveState() {
        try {
            val stateFile = File(filesDir, ACTIVE_STATE_FILE)
            if (!stateFile.exists()) return
            val obj = JSONObject(stateFile.readText())
            currentUrl = obj.optString("url", "")
            currentSavePath = obj.optString("savePath", "")
            currentMusicCopyPath = obj.optString("musicCopyPath").takeIf { it.isNotBlank() && it != "null" }
            currentTitle = obj.optString("title", "Downloading Media")
            currentSourceUrl = obj.optString("sourceUrl", "")
            currentThumbnailUrl = obj.optString("thumbnailUrl", "")
            currentMediaType = obj.optString("mediaType", "video")
            currentPlatform = obj.optString("platform", "Social")
            currentHeadersJson = obj.optString("headersJson", "{}")
            currentIsImage = obj.optBoolean("isImage", false)
            currentIsAudio = obj.optBoolean("isAudio", false)
            currentKnownTotal = obj.optLong("knownTotal", 0L)
        } catch (_: Exception) {
        }
    }

    private fun applyHeadersJson(conn: HttpURLConnection, rawJson: String) {
        try {
            val obj = JSONObject(rawJson)
            val keys = obj.keys()
            while (keys.hasNext()) {
                val k = keys.next()
                val v = obj.optString(k)
                if (k.isNotBlank() && v.isNotBlank()) {
                    conn.setRequestProperty(k, v)
                }
            }
        } catch (_: Exception) {
        }
    }

    private fun parseContentRangeTotal(header: String?): Long? {
        if (header.isNullOrBlank()) return null
        val idx = header.lastIndexOf('/')
        if (idx < 0 || idx == header.length - 1) return null
        val tail = header.substring(idx + 1).trim()
        if (tail == "*") return null
        val parsed = tail.toLongOrNull()
        return if (parsed != null && parsed > 0L) parsed else null
    }

    private fun imageExtensionFromContentType(contentType: String?): String? {
        val ct = contentType?.lowercase()?.substringBefore(';')?.trim() ?: return null
        return when (ct) {
            "image/jpeg", "image/jpg" -> "jpg"
            "image/png" -> "png"
            "image/webp" -> "webp"
            "image/gif" -> "gif"
            "image/bmp" -> "bmp"
            else -> null
        }
    }

    private fun formatBytes(bytes: Long): String {
        if (bytes <= 0L) return "0 KB"
        val mb = bytes / (1024.0 * 1024.0)
        return if (mb < 1.0) {
            "${bytes / 1024L} KB"
        } else {
            String.format("%.1f MB", mb)
        }
    }

    private fun acquireWakeLock() {
        if (wakeLock?.isHeld == true) return
        try {
            val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
            wakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "toolmate:download_wl").apply {
                setReferenceCounted(false)
                acquire(120 * 60 * 1000L)
            }
        } catch (_: Exception) {
        }
    }

    private fun releaseWakeLock() {
        try {
            if (wakeLock?.isHeld == true) {
                wakeLock?.release()
            }
        } catch (_: Exception) {
        } finally {
            wakeLock = null
        }
    }

    companion object {
        const val CHANNEL_ID = "toolmate_downloads"
        const val COMPLETE_CHANNEL_ID = "toolmate_downloads_done"
        const val NOTIFICATION_ID = 8801
        const val COMPLETE_NOTIFICATION_ID = 8802

        const val ACTION_START = "com.rising.toolmate.action.START_DOWNLOAD"
        const val ACTION_PAUSE = "com.rising.toolmate.action.PAUSE_DOWNLOAD"
        const val ACTION_RESUME = "com.rising.toolmate.action.RESUME_DOWNLOAD"
        const val ACTION_CANCEL = "com.rising.toolmate.action.CANCEL_DOWNLOAD"
        const val ACTION_STOP = "com.rising.toolmate.action.STOP_DOWNLOAD_KEEP_ALIVE"

        const val EXTRA_URL = "url"
        const val EXTRA_SAVE_PATH = "savePath"
        const val EXTRA_MUSIC_COPY_PATH = "musicCopyPath"
        const val EXTRA_TITLE = "title"
        const val EXTRA_SOURCE_URL = "sourceUrl"
        const val EXTRA_THUMBNAIL_URL = "thumbnailUrl"
        const val EXTRA_MEDIA_TYPE = "mediaType"
        const val EXTRA_PLATFORM = "platform"
        const val EXTRA_HEADERS_JSON = "headersJson"
        const val EXTRA_IS_IMAGE = "isImage"
        const val EXTRA_IS_AUDIO = "isAudio"
        const val EXTRA_TOTAL_BYTES = "totalBytes"
        const val EXTRA_PLAY_PAYLOAD = "toolmate_play_payload"
        const val EXTRA_FROM_PROGRESS_NOTIFICATION = "toolmate_from_progress_notification"
        const val ACTION_DOWNLOAD_STATE_BROADCAST = "com.rising.toolmate.DOWNLOAD_STATE"
        const val EXTRA_STATE_JSON = "stateJson"

        private const val ACTIVE_STATE_FILE = "dl_active_state.json"
        private const val DONE_FILE_PREFIX = "dl_done_"

        private fun persistPendingCompleted(context: Context, item: JSONObject) {
            try {
                val file = File(context.filesDir, "$DONE_FILE_PREFIX${System.currentTimeMillis()}.json")
                file.writeText(item.toString())
            } catch (_: Exception) {
            }
        }

        fun consumePendingCompleted(context: Context): List<String> {
            return try {
                val files = context.filesDir.listFiles { _, name ->
                    name.startsWith(DONE_FILE_PREFIX) && name.endsWith(".json")
                } ?: return emptyList()
                files.sortBy { it.name }
                val list = ArrayList<String>(files.size)
                for (f in files) {
                    try {
                        val text = f.readText()
                        if (text.isNotBlank()) list.add(text)
                        f.delete()
                    } catch (_: Exception) {
                    }
                }
                list
            } catch (_: Exception) {
                emptyList()
            }
        }

        fun readActiveState(context: Context): Map<String, Any?>? {
            return try {
                val stateFile = File(context.filesDir, ACTIVE_STATE_FILE)
                if (!stateFile.exists()) return null
                val obj = JSONObject(stateFile.readText())
                jsonToMap(obj)
            } catch (_: Exception) {
                null
            }
        }

        fun jsonToMap(obj: JSONObject): Map<String, Any?> {
            val map = HashMap<String, Any?>()
            val keys = obj.keys()
            while (keys.hasNext()) {
                val k = keys.next()
                val v = obj.opt(k)
                map[k] = if (v == JSONObject.NULL) null else v
            }
            return map
        }
    }
}
