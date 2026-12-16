package com.yourscreenchibi.your_screen_chibi

import android.Manifest
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.net.Uri
import android.os.BatteryManager
import android.os.Build
import android.provider.Settings
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Bridge between the Controls-Only Flutter app and the native Android
 * ChibiOverlayService (permissions, start/stop, movement settings, mood updates,
 * and live test triggers).
 */
class MainActivity : FlutterActivity() {

    companion object {
        private const val TAG = "ChibiOverlay"
        private const val CONTROL_CHANNEL = "com.yourscreenchibi/control"
        private const val REQ_NOTIF_PERMISSION = 9001
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CONTROL_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "hasOverlayPermission" -> {
                        val granted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            Settings.canDrawOverlays(this)
                        } else {
                            true
                        }
                        result.success(granted)
                    }

                    "requestOverlayPermission" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M &&
                            !Settings.canDrawOverlays(this)
                        ) {
                            val intent = Intent(
                                Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                                Uri.parse("package:$packageName")
                            )
                            startActivity(intent)
                        }
                        result.success(true)
                    }

                    "startOverlay" -> {
                        Log.i(TAG, "MainActivity.startOverlay invoked")
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M &&
                            !Settings.canDrawOverlays(this)
                        ) {
                            result.success(false)
                            return@setMethodCallHandler
                        }
                        requestNotificationPermissionIfNeeded()
                        val serviceIntent = Intent(this, ChibiOverlayService::class.java)
                        try {
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                                startForegroundService(serviceIntent)
                            } else {
                                startService(serviceIntent)
                            }
                            result.success(true)
                        } catch (t: Throwable) {
                            Log.e(TAG, "Failed to start overlay service", t)
                            result.error("START_FAILED", t.message, null)
                        }
                    }

                    "stopOverlay" -> {
                        stopService(Intent(this, ChibiOverlayService::class.java))
                        result.success(true)
                    }

                    "isOverlayRunning" -> {
                        result.success(ChibiOverlayService.isRunning)
                    }

                    "hasHomeWatcherPermission" -> {
                        result.success(isHomeWatcherEnabled())
                    }

                    "requestHomeWatcherPermission" -> {
                        try {
                            val intent = Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS).apply {
                                flags = Intent.FLAG_ACTIVITY_NEW_TASK
                            }
                            startActivity(intent)
                        } catch (_: Exception) {
                        }
                        result.success(true)
                    }

                    "goToHomeScreen" -> {
                        val homeIntent = Intent(Intent.ACTION_MAIN).apply {
                            addCategory(Intent.CATEGORY_HOME)
                            flags = Intent.FLAG_ACTIVITY_NEW_TASK
                        }
                        startActivity(homeIntent)
                        result.success(true)
                    }

                    "setMusicMood" -> {
                        val mood = call.argument<String>("mood") ?: "auto"
                        ChibiOverlayService.sendToOverlay("setMusicMood", mapOf("mood" to mood))
                        result.success(true)
                    }

                    "setExpression" -> {
                        val expr = call.argument<String>("expression") ?: "auto"
                        ChibiOverlayService.sendToOverlay("setExpression", mapOf("expression" to expr))
                        result.success(true)
                    }

                    "setActivityLevel" -> {
                        val level = call.argument<String>("level") ?: "lively"
                        ChibiOverlayService.setActivityLevel(level)
                        result.success(true)
                    }

                    "setChibiScale" -> {
                        val scale = (call.argument<Double>("scale") ?: 1.0).toFloat()
                        ChibiOverlayService.setChibiScale(scale)
                        result.success(true)
                    }

                    "setContextMode" -> {
                        val mode = call.argument<String>("mode") ?: "auto"
                        ChibiOverlayService.setContextMode(mode)
                        result.success(true)
                    }

                    "triggerDemo" -> {
                        val action = call.argument<String>("action") ?: ""
                        when (action) {
                            "look_around" -> ChibiOverlayService.triggerIdleLookAround()
                            "wave" -> ChibiOverlayService.triggerWave()
                            "sit" -> ChibiOverlayService.triggerCozySit()
                            "lounge" -> ChibiOverlayService.triggerCozySit()
                            "hop" -> ChibiOverlayService.triggerHop()
                            "keyboard_slam" -> ChibiOverlayService.triggerKeyboardSlamDemo()
                            "shake" -> ChibiOverlayService.sendToOverlay("onShake", null)
                            "low_battery" -> ChibiOverlayService.sendToOverlay(
                                "onBattery",
                                mapOf("level" to 12, "isCharging" to false, "isDemo" to true)
                            )
                            "charging" -> ChibiOverlayService.sendToOverlay(
                                "onBattery",
                                mapOf("level" to 65, "isCharging" to true, "isDemo" to true)
                            )
                            "app_uninstall" -> ChibiOverlayService.triggerCutscene(
                                "app_uninstall",
                                mapOf(
                                    "appName" to "Old Game",
                                    "iconBytes" to null,
                                    "startAppNormX" to 0.44,
                                    "startAppNormY" to 0.22
                                )
                            )
                            "platform_climb" -> ChibiOverlayService.triggerCutscene(
                                "platform_climb",
                                mapOf(
                                    "targetLabel" to "High Note!",
                                    "targetNormalizedX" to 0.52,
                                    "targetNormalizedY" to 0.30
                                )
                            )
                            "reset" -> ChibiOverlayService.resetContextAndRoaming()
                        }
                        result.success(true)
                    }

                    "getBatteryStatus" -> {
                        val filter = IntentFilter(Intent.ACTION_BATTERY_CHANGED)
                        val batteryIntent = registerReceiver(null, filter)
                        val level = batteryIntent?.getIntExtra(BatteryManager.EXTRA_LEVEL, 100) ?: 100
                        val scale = batteryIntent?.getIntExtra(BatteryManager.EXTRA_SCALE, 100) ?: 100
                        val pct = if (scale > 0) (level * 100) / scale else 100
                        val status = batteryIntent?.getIntExtra(BatteryManager.EXTRA_STATUS, -1) ?: -1
                        val isCharging = status == BatteryManager.BATTERY_STATUS_CHARGING ||
                            status == BatteryManager.BATTERY_STATUS_FULL
                        result.success(mapOf("level" to pct, "isCharging" to isCharging))
                    }

                    else -> result.notImplemented()
                }
            }
    }

    private fun isHomeWatcherEnabled(): Boolean {
        if (ChibiHomeScreenWatcherService.isConnected) return true
        return try {
            val enabled = Settings.Secure.getString(
                contentResolver,
                Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
            ) ?: return false
            val target = "$packageName/${ChibiHomeScreenWatcherService::class.java.name}"
            val shortTarget = "$packageName/.ChibiHomeScreenWatcherService"
            enabled.split(':').any {
                it.equals(target, ignoreCase = true) ||
                    it.equals(shortTarget, ignoreCase = true)
            }
        } catch (_: Exception) {
            false
        }
    }

    private fun requestNotificationPermissionIfNeeded() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            if (checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
                PackageManager.PERMISSION_GRANTED
            ) {
                requestPermissions(
                    arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                    REQ_NOTIF_PERMISSION
                )
            }
        }
    }
}
