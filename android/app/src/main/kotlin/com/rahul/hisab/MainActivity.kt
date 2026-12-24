package com.rahul.hisab

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private var pending: MethodChannel.Result? = null
    private val draft get() = File(cacheDir, "backup.json")
    private var action: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (savedInstanceState == null) take(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        take(intent)
    }

    private fun take(intent: Intent) {
        if (intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY == 0) action = intent.getStringExtra(KasuWidget.ACTION)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "hisab/widgets").setMethodCallHandler { call, result ->
            when (call.method) {
                "update" -> {
                    val edit = getSharedPreferences(KasuWidget.PREFS, MODE_PRIVATE).edit().clear()
                    call.arguments<Map<String, String>>()!!.forEach { (key, value) -> edit.putString(key, value) }
                    edit.apply()
                    KasuWidget.refresh(this)
                    result.success(null)
                }
                "action" -> {
                    result.success(action)
                    action = null
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "hisab/files").setMethodCallHandler { call, result ->
            if (call.method != "save") return@setMethodCallHandler result.notImplemented()
            if (pending != null) return@setMethodCallHandler result.error("busy", null, null)
            draft.writeText(call.argument<String>("content")!!)
            pending = result
            val intent = Intent(Intent.ACTION_CREATE_DOCUMENT)
                .addCategory(Intent.CATEGORY_OPENABLE)
                .setType("application/json")
                .putExtra(Intent.EXTRA_TITLE, call.argument<String>("name"))
            try {
                startActivityForResult(intent, SAVE)
            } catch (e: ActivityNotFoundException) {
                pending = null
                result.error("picker", e.message, null)
            }
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != SAVE) return super.onActivityResult(requestCode, resultCode, data)
        val result = pending
        pending = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            draft.delete()
            result?.success(false)
            return
        }
        try {
            contentResolver.openOutputStream(uri, "wt")!!.use { out -> draft.inputStream().use { it.copyTo(out) } }
            draft.delete()
            result?.success(true)
        } catch (e: Exception) {
            result?.error("write", e.message, null)
        }
    }

    private companion object {
        const val SAVE = 4201
    }
}
