package com.fieldbim.field_bim_viewer

import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlin.concurrent.thread

class MainActivity : FlutterActivity() {
    private var bridge: ImportBridge? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        flutterEngine.platformViewsController.registry.registerViewFactory(
            "fbv/filament",
            FilamentViewFactory(flutterEngine.dartExecutor.binaryMessenger),
        )
        val imported = ImportBridge(
            this,
            flutterEngine.dartExecutor.binaryMessenger,
            ::launchPicker,
            ::launchSave,
        )
        imported.attach()
        bridge = imported
        imported.consume(intent)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "fbv/occt")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "probe" -> thread {
                        val text = OcctProbe().run(this)
                        runOnUiThread { result.success(text) }
                    }
                    "readBrep" -> {
                        val path = call.argument<String>("path") ?: ""
                        val maxBytes = call.argument<Int>("maxBytes") ?: (32 * 1024 * 1024)
                        val maxMillis = call.argument<Int>("maxMillis") ?: 2000
                        thread {
                            val text = OcctProbe().readBrep(path, maxBytes, maxMillis)
                            runOnUiThread { result.success(text) }
                        }
                    }
                    "loadExact" -> {
                        val path = call.argument<String>("path") ?: ""
                        val maxBytes = call.argument<Int>("maxBytes") ?: (32 * 1024 * 1024)
                        val maxMillis = call.argument<Int>("maxMillis") ?: 2000
                        thread {
                            val text = OcctProbe().loadExact(path, maxBytes, maxMillis)
                            runOnUiThread { result.success(text) }
                        }
                    }
                    "dropExact" -> thread {
                        val text = OcctProbe().dropExact()
                        runOnUiThread { result.success(text) }
                    }
                    "measureExact" -> thread {
                        val text = OcctProbe().measureExact()
                        runOnUiThread { result.success(text) }
                    }
                    "measureBox" -> thread {
                        val text = OcctProbe().measureBox()
                        runOnUiThread { result.success(text) }
                    }
                    "distanceExact" -> {
                        val path = call.argument<String>("path") ?: ""
                        val maxBytes = call.argument<Int>("maxBytes") ?: (32 * 1024 * 1024)
                        val maxMillis = call.argument<Int>("maxMillis") ?: 2000
                        thread {
                            val text = OcctProbe().distanceExact(path, maxBytes, maxMillis)
                            runOnUiThread { result.success(text) }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        bridge?.consume(intent)
    }

    @Deprecated("AndroidX Activity Result is unavailable on FlutterActivity")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        val uri: Uri? = if (resultCode == RESULT_OK) data?.data else null
        if (requestCode == OPEN_PACKAGE) bridge?.onPicked(uri)
        if (requestCode == SAVE_CSV) bridge?.onSavePicked(uri)
    }

    private fun launchSave(name: String) {
        val save = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "text/csv"
            putExtra(Intent.EXTRA_TITLE, name)
            addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
        }
        @Suppress("DEPRECATION")
        startActivityForResult(save, SAVE_CSV)
    }

    private fun launchPicker() {
        val pick = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "*/*"
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        @Suppress("DEPRECATION")
        startActivityForResult(pick, OPEN_PACKAGE)
    }

    companion object {
        private const val OPEN_PACKAGE = 0xFB71
        private const val SAVE_CSV = 0xFB72
    }
}
