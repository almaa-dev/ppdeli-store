package com.ppdeli.deliverystore

import android.app.ActivityManager
import android.content.Context
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Native host for the ordinary Android "Screen Pinning" (App Pinning) feature.
 *
 * The implementation uses only the official public APIs:
 *  - [Activity.startLockTask]  -> requests Screen Pinning (the system shows its own
 *                                 confirmation dialog on ordinary, non-managed devices).
 *  - [Activity.stopLockTask]   -> stops the pinning session when Android allows it
 *                                 (fully managed / LOCKED mode). On ordinary devices the
 *                                 system keeps control and the user has to use the
 *                                 supported system gesture to leave Screen Pinning.
 *  - [ActivityManager.getLockTaskModeState] -> the *actual* current state
 *                                 (NONE / PINNED / LOCKED).
 *
 * No Device Owner, enterprise or security-bypass APIs are used.
 */
class MainActivity : FlutterActivity() {

    private companion object {
        const val CHANNEL_NAME = "com.ppdeli.deliverystore/app_pinning"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL_NAME)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isSupported" -> result.success(isSupported())
                    "getStatus" -> result.success(buildStatus())
                    "startPinning" -> handleStartPinning(result)
                    "stopPinning" -> handleStopPinning(result)
                    else -> result.notImplemented()
                }
            }
    }

    /** Screen Pinning exists since API 21, but the lock task state can only be read since API 23. */
    private fun isSupported(): Boolean = Build.VERSION.SDK_INT >= Build.VERSION_CODES.M

    private fun activityManager(): ActivityManager? =
        getSystemService(Context.ACTIVITY_SERVICE) as? ActivityManager

    private fun lockTaskModeState(): Int {
        if (!isSupported()) {
            return ActivityManager.LOCK_TASK_MODE_NONE
        }
        val manager = activityManager() ?: return ActivityManager.LOCK_TASK_MODE_NONE
        return try {
            manager.lockTaskModeState
        } catch (error: Throwable) {
            ActivityManager.LOCK_TASK_MODE_NONE
        }
    }

    private fun buildStatus(): Map<String, Any> {
        val state = lockTaskModeState()
        val mode = when (state) {
            ActivityManager.LOCK_TASK_MODE_LOCKED -> "locked"
            ActivityManager.LOCK_TASK_MODE_PINNED -> "pinned"
            else -> "none"
        }
        return mapOf(
            "supported" to isSupported(),
            "lockTaskModeState" to state,
            "mode" to mode,
            "isPinned" to (mode == "pinned"),
            "isLocked" to (mode == "locked"),
        )
    }

    private fun handleStartPinning(result: MethodChannel.Result) {
        if (!isSupported()) {
            result.success(
                mapOf(
                    "requested" to false,
                    "error" to "unsupported",
                    "status" to buildStatus(),
                ),
            )
            return
        }
        try {
            // On an ordinary device this opens the native Screen Pinning confirmation UI.
            startLockTask()
            result.success(
                mapOf(
                    "requested" to true,
                    "error" to null,
                    "status" to buildStatus(),
                ),
            )
        } catch (error: Throwable) {
            result.success(
                mapOf(
                    "requested" to false,
                    "error" to (error.message ?: error.javaClass.simpleName),
                    "status" to buildStatus(),
                ),
            )
        }
    }

    private fun handleStopPinning(result: MethodChannel.Result) {
        try {
            // Works when the task is in LOCKED (managed) mode. In ordinary PINNED mode
            // Android ignores the request and the user must use the system gesture.
            stopLockTask()
            result.success(
                mapOf(
                    "requested" to true,
                    "error" to null,
                    "status" to buildStatus(),
                ),
            )
        } catch (error: Throwable) {
            result.success(
                mapOf(
                    "requested" to false,
                    "error" to (error.message ?: error.javaClass.simpleName),
                    "status" to buildStatus(),
                ),
            )
        }
    }
}
