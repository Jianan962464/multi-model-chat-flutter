package com.example.multi_model_chat_flutter

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.provider.OpenableColumns
import android.util.Base64
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var pendingResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "mmchat/files")
            .setMethodCallHandler { call, result ->
                if (call.method == "pickFiles") {
                    if (pendingResult != null) {
                        result.error("busy", "已有文件选择进行中", null)
                        return@setMethodCallHandler
                    }
                    pendingResult = result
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
                    startActivityForResult(intent, REQUEST_PICK_FILES)
                } else {
                    result.notImplemented()
                }
            }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != REQUEST_PICK_FILES) return
        val result = pendingResult ?: return
        pendingResult = null
        if (resultCode != Activity.RESULT_OK || data == null) {
            result.success(emptyList<Map<String, String>>())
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
                    val bytes = contentResolver.openInputStream(uri)?.use { input ->
                        val buffer = ByteArray(8 * 1024 * 1024 + 1)
                        var total = 0
                        while (total < buffer.size) {
                            val read = input.read(buffer, total, buffer.size - total)
                            if (read < 0) break
                            total += read
                        }
                        buffer.copyOf(total)
                    } ?: continue
                    out.add(
                        mapOf(
                            "name" to name,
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

    private fun queryDisplayName(uri: Uri): String? {
        contentResolver.query(uri, null, null, null, null)?.use { cursor ->
            val idx = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
            if (idx >= 0 && cursor.moveToFirst()) return cursor.getString(idx)
        }
        return uri.lastPathSegment
    }

    companion object {
        private const val REQUEST_PICK_FILES = 4101
    }
}
