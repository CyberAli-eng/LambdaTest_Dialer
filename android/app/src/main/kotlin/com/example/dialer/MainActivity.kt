package com.example.dialer

import android.content.*
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.plugin.common.MethodChannel
import com.example.dialer.overlay.OverlayService

class MainActivity : FlutterActivity() {

    private val platformChannel = "com.example.dialer/platform_channel"
    private val callChannel = "com.example.dialer/call_channel"

    private lateinit var platform: MethodChannel
    private lateinit var call: MethodChannel

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)

        // ✅ Cache the FlutterEngine so OverlayService can talk to Flutter
        FlutterEngineCache.getInstance().put("my_engine_id", engine)

        platform = MethodChannel(engine.dartExecutor.binaryMessenger, platformChannel)
        call = MethodChannel(engine.dartExecutor.binaryMessenger, callChannel)

        platform.setMethodCallHandler { call, result ->
            when (call.method) {

                "checkOverlayPermission" -> {
                    result.success(Settings.canDrawOverlays(this))
                }
                "requestOverlayPermission" -> {
                    val intent = Intent(
                        Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                        Uri.parse("package:$packageName")
                    )
                    startActivity(intent)
                    result.success(true)
                }
                "startOverlayService" -> {
                    val name = call.argument<String>("contactName") ?: "Unknown"
                    val number = call.argument<String>("phoneNumber") ?: ""
                    val i = Intent(this, OverlayService::class.java).apply {
                        putExtra(OverlayService.EXTRA_NAME, name)
                        putExtra(OverlayService.EXTRA_NUMBER, number)
                    }
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        startForegroundService(i)
                    } else {
                        startService(i)
                    }
                    result.success(true)
                }
                "listRecordings" -> {
                    val phone = call.argument<String>("phoneNumber") ?: ""
                    val recs = getRecordingsForPhone(phone)
                    result.success(recs)
                }
                "stopOverlayService" -> {
                    stopService(Intent(this, OverlayService::class.java))
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }

        call.setMethodCallHandler { methodCall, result ->
            when (methodCall.method) {
                "makeCall" -> {
                    val number = methodCall.argument<String>("phoneNumber") ?: ""
                    val i = Intent(Intent.ACTION_CALL, Uri.parse("tel:$number"))
                    startActivity(i)
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun getRecordingsForPhone(phone: String): List<String> {
        val dir = getExternalFilesDir("com/example/dialer/recording") ?: filesDir
        val norm = phone.replace("[^0-9+]".toRegex(), "")
        val list = dir.listFiles()?.filter { it.name.contains(norm) }?.map { it.absolutePath } ?: emptyList()
        return list
    }}
