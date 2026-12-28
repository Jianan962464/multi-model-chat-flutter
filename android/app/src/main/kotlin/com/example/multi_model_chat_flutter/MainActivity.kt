package com.example.multi_model_chat_flutter

import android.Manifest
import android.app.Activity
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.net.Uri
import android.provider.MediaStore
import android.provider.OpenableColumns
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import android.util.Base64
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream

class MainActivity : FlutterActivity() {
    private var pendingResult: MethodChannel.Result? = null
    private var pendingIsCamera = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "mmchat/files")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "pickFiles", "pickCamera", "pickImages" -> {
                        if (pendingResult != null) {
                            result.error("busy", "已有选择进行中", null)
                            return@setMethodCallHandler
                        }
                        pendingResult = result
                        pendingIsCamera = call.method == "pickCamera"
                        if (call.method == "pickImages") {
                            val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                                addCategory(Intent.CATEGORY_OPENABLE)
                                type = "image/*"
                                putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true)
                            }
                            startActivityForResult(intent, REQUEST_PICK)
                        } else if (pendingIsCamera) {
                            val intent = Intent(MediaStore.ACTION_IMAGE_CAPTURE)
                            startActivityForResult(intent, REQUEST_PICK)
                        } else {
                            val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                                addCategory(Intent.CATEGORY_OPENABLE)
                                type = "*/*"
                                putExtra(
                                    Intent.EXTRA_MIME_TYPES,
                                    arrayOf(
                                        "image/*",
                                        "text/*",
                                        "application/json",
                                        "application/xml",
                                        "application/octet-stream"
                                    )
                                )
                                putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true)
                            }
                            startActivityForResult(intent, REQUEST_PICK)
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "mmchat/notify")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "requestPermission" -> {
                        if (Build.VERSION.SDK_INT >= 33 &&
                            ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS)
                                != PackageManager.PERMISSION_GRANTED) {
                            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), REQUEST_NOTIFY)
                        }
                        result.success(true)
                    }
                    "show" -> {
                        showTaskNotification(
                            call.argument<Int>("id") ?: 1,
                            call.argument<String>("title") ?: "翰林院",
                            call.argument<String>("body") ?: ""
                        )
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun showTaskNotification(id: Int, title: String, body: String) {
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel("tasks", "派活任务", NotificationManager.IMPORTANCE_DEFAULT)
            )
        }
        val intent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val pending = PendingIntent.getActivity(
            this, id, intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val notification = NotificationCompat.Builder(this, "tasks")
            .setSmallIcon(android.R.drawable.ic_dialog_info)
            .setContentTitle(title)
            .setContentText(body)
            .setContentIntent(pending)
            .setAutoCancel(true)
            .build()
        try { NotificationManagerCompat.from(this).notify(id, notification) } catch (_: SecurityException) {}
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != REQUEST_PICK) return
        val result = pendingResult ?: return
        val isCamera = pendingIsCamera
        pendingResult = null
        if (resultCode != Activity.RESULT_OK || data == null) {
            result.success(emptyList<Map<String, String>>())
            return
        }
        if (isCamera) {
            val bitmap = data.extras?.get("data") as? Bitmap
            if (bitmap == null) {
                result.success(emptyList<Map<String, String>>())
                return
            }
            val scaled = scaleBitmap(bitmap, 1280)
            val stream = ByteArrayOutputStream()
            scaled.compress(Bitmap.CompressFormat.JPEG, 85, stream)
            result.success(
                listOf(
                    mapOf(
                        "name" to "camera_${System.currentTimeMillis()}.jpg",
                        "base64" to Base64.encodeToString(
                            stream.toByteArray(), Base64.NO_WRAP
                        )
                    )
                )
            )
            return
        }
        val uris = mutableListOf<Uri>()
        val clip = data.clipData
        if (clip != null) {
            for (i in 0 until clip.itemCount) {
                clip.getItemAt(i).uri?.let { uris.add(it) }
            }
        } else {
            data.data?.let { uris.add(it) }
        }
        Thread {
            val out = mutableListOf<Map<String, String>>()
            for (uri in uris.take(6)) {
                try {
                    val name = queryDisplayName(uri) ?: "附件"
                    val raw = contentResolver.openInputStream(uri)?.use { input ->
                        val buffer = ByteArray(16 * 1024 * 1024 + 1)
                        var total = 0
                        while (total < buffer.size) {
                            val read = input.read(buffer, total, buffer.size - total)
                            if (read < 0) break
                            total += read
                        }
                        buffer.copyOf(total)
                    } ?: continue
                    var outName = name
                    val bytes = if (isImageName(name)) {
                        val compressed = compressImage(raw)
                        if (compressed != null && compressed.size < raw.size) {
                            // 压缩后是 JPEG，扩展名同步改 .jpg，避免 mime 与内容不符
                            outName = name.substringBeforeLast('.') + ".jpg"
                            compressed
                        } else {
                            raw
                        }
                    } else {
                        raw
                    }
                    out.add(
                        mapOf(
                            "name" to outName,
                            "base64" to Base64.encodeToString(bytes, Base64.NO_WRAP)
                        )
                    )
                } catch (_: Exception) {
                    // 单个文件读取失败跳过，其余继续
                }
            }
            runOnUiThread { result.success(out) }
        }.start()
    }

    private fun isImageName(name: String): Boolean {
        val lower = name.lowercase()
        return lower.endsWith(".jpg") || lower.endsWith(".jpeg") ||
            lower.endsWith(".png") || lower.endsWith(".webp") ||
            lower.endsWith(".bmp")
    }

    private fun scaleBitmap(bitmap: Bitmap, maxDim: Int): Bitmap {
        val w = bitmap.width
        val h = bitmap.height
        val longest = maxOf(w, h)
        if (longest <= maxDim) return bitmap
        val ratio = maxDim.toFloat() / longest
        return Bitmap.createScaledBitmap(
            bitmap, (w * ratio).toInt(), (h * ratio).toInt(), true
        )
    }

    private fun compressImage(raw: ByteArray): ByteArray? {
        val bitmap = BitmapFactory.decodeByteArray(raw, 0, raw.size) ?: return null
        val scaled = scaleBitmap(bitmap, 1280)
        val stream = ByteArrayOutputStream()
        scaled.compress(Bitmap.CompressFormat.JPEG, 85, stream)
        val out = stream.toByteArray()
        return if (out.size < raw.size) out else raw
    }

    private fun queryDisplayName(uri: Uri): String? {
        contentResolver.query(uri, null, null, null, null)?.use { cursor ->
            val idx = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
            if (idx >= 0 && cursor.moveToFirst()) return cursor.getString(idx)
        }
        return uri.lastPathSegment
    }

    companion object {
        private const val REQUEST_PICK = 4101
        private const val REQUEST_NOTIFY = 4102
    }
}
