package org.BroTech.gege.brother_orientation

import android.app.Activity
import android.app.Application
import android.content.ComponentCallbacks
import android.content.pm.ActivityInfo
import android.content.res.Configuration
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.view.Surface
import android.view.WindowInsets
import android.view.WindowInsetsController
import android.view.WindowManager
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.function.IntConsumer

class BrotherOrientationPlugin :
    FlutterPlugin,
    ActivityAware,
    MethodChannel.MethodCallHandler,
    Application.ActivityLifecycleCallbacks,
    ComponentCallbacks {

    private var methodChannel: MethodChannel? = null
    private var proposedChannel: EventChannel? = null
    private var gravityChannel: EventChannel? = null

    private var activity: Activity? = null
    private var application: Application? = null

    private var proposedRotationSink: EventChannel.EventSink? = null
    private var proposedRotationListener: IntConsumer? = null
    private var proposedRotationOffset = 0
    private var gravitySink: EventChannel.EventSink? = null
    private var gravityArgs: List<*>? = null
    private var gravityRotation: GravityRotationMonitor? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        val messenger = binding.binaryMessenger
        methodChannel = MethodChannel(messenger, "brother_orientation/method").also {
            it.setMethodCallHandler(this)
        }
        proposedChannel = EventChannel(messenger, "brother_orientation/proposed").also {
            it.setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                    startProposedRotation(events)
                }

                override fun onCancel(arguments: Any?) {
                    stopProposedRotation()
                }
            })
        }
        gravityChannel = EventChannel(messenger, "brother_orientation/gravity").also {
            it.setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                    gravitySink = events
                    gravityArgs = arguments as List<*>
                    startGravityRotation()
                }

                override fun onCancel(arguments: Any?) {
                    stopGravityRotation(clearSink = true)
                }
            })
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        methodChannel?.setMethodCallHandler(null)
        proposedChannel?.setStreamHandler(null)
        gravityChannel?.setStreamHandler(null)
        methodChannel = null
        proposedChannel = null
        gravityChannel = null
        stopProposedRotation()
        stopGravityRotation()
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        attachActivity(binding.activity)
    }

    override fun onDetachedFromActivityForConfigChanges() {
        detachActivity(clearSinks = false)
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        attachActivity(binding.activity)
    }

    override fun onDetachedFromActivity() {
        detachActivity(clearSinks = true)
    }

    private fun attachActivity(act: Activity) {
        detachActivity(clearSinks = false)
        activity = act
        application = act.application.also { app ->
            app.registerActivityLifecycleCallbacks(this)
            app.registerComponentCallbacks(this)
        }
        proposedRotationSink?.let { startProposedRotation(it) }
        if (gravitySink != null && gravityArgs != null) startGravityRotation()
    }

    private fun detachActivity(clearSinks: Boolean) {
        stopProposedRotation(clearSink = clearSinks)
        stopGravityRotation(clearSink = clearSinks)
        application?.let { app ->
            app.unregisterActivityLifecycleCallbacks(this)
            app.unregisterComponentCallbacks(this)
        }
        application = null
        activity = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val act = activity
        when (call.method) {
            "systemAutoRotate" -> {
                if (act == null) {
                    result.success(true)
                    return
                }
                result.success(
                    Settings.System.getInt(
                        act.contentResolver,
                        Settings.System.ACCELEROMETER_ROTATION,
                        0,
                    ) == 1
                )
            }
            "setRequestedOrientation" -> {
                act?.requestedOrientation = call.arguments as Int
                result.success(null)
            }
            "currentOrientation" -> {
                result.success(act?.let { currentOrientationRequest(it) })
            }
            "updateGravityConfig" -> {
                val args = call.arguments as List<*>
                gravityArgs = args
                gravityRotation?.updateConfig(args)
                result.success(null)
            }
            "setAndroidSystemBars" -> {
                if (act != null) {
                    applyAndroidSystemBars(act, call.arguments as List<*>)
                }
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun startProposedRotation(events: EventChannel.EventSink) {
        stopProposedRotation(clearSink = false)
        proposedRotationSink = events
        val act = activity ?: return
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE) return

        proposedRotationOffset = portraitRotationOffset(act, rawDisplayRotation(act))
        val listener = IntConsumer { rotation ->
            proposedRotationSink?.success((rotation + proposedRotationOffset) and 3)
        }
        proposedRotationListener = listener
        try {
            act.windowManager.addProposedRotationListener(act.mainExecutor, listener)
        } catch (_: Throwable) {
            stopProposedRotation(clearSink = false)
        }
    }

    private fun stopProposedRotation(clearSink: Boolean = true) {
        val act = activity
        if (act != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            proposedRotationListener?.let { listener ->
                try {
                    act.windowManager.removeProposedRotationListener(listener)
                } catch (_: Throwable) {
                }
            }
        }
        proposedRotationListener = null
        if (clearSink) proposedRotationSink = null
    }

    private fun startGravityRotation() {
        stopGravityRotation(clearSink = false)
        val act = activity ?: return
        val events = gravitySink ?: return
        val args = gravityArgs ?: return
        gravityRotation = GravityRotationMonitor.start(
            act,
            args,
            events,
            { portraitRotationOffset(act, rawDisplayRotation(act)) },
            { rawDisplayRotation(act) },
        )
    }

    private fun stopGravityRotation(clearSink: Boolean = true) {
        val monitor = gravityRotation
        gravityRotation = null
        monitor?.stop()
        if (clearSink) {
            gravitySink = null
            gravityArgs = null
        }
    }

    private fun applyAndroidSystemBars(act: Activity, args: List<*>) {
        val window = act.window ?: return
        val hideMask = (args[0] as Number).toInt()
        val behavior = (args[1] as Number).toInt()
        val cutoutMode = (args[2] as Number).toInt()
        val statusBarContrast = (args[3] as Number).toInt()
        val navBarContrast = (args[4] as Number).toInt()

        if (cutoutMode != 0 && Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val lp = window.attributes
            val nextCutout = when (cutoutMode) {
                1 -> WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_DEFAULT
                2 -> WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
                3 -> WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_NEVER
                4 -> if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                    WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_ALWAYS
                } else {
                    WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
                }
                else -> lp.layoutInDisplayCutoutMode
            }
            if (lp.layoutInDisplayCutoutMode != nextCutout) {
                lp.layoutInDisplayCutoutMode = nextCutout
                window.attributes = lp
            }
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            if (statusBarContrast != 0) {
                window.isStatusBarContrastEnforced = statusBarContrast == 1
            }
            if (navBarContrast != 0) {
                window.isNavigationBarContrastEnforced = navBarContrast == 1
            }
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R && hideMask >= 0) {
            val controller = window.insetsController ?: return
            if (behavior == 1 || behavior == 2) {
                controller.systemBarsBehavior = if (behavior == 2) {
                    WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
                } else {
                    WindowInsetsController.BEHAVIOR_DEFAULT
                }
            }
            var hideTypes = 0
            var showTypes = 0
            if ((hideMask and 1) != 0) hideTypes = hideTypes or WindowInsets.Type.statusBars()
            else showTypes = showTypes or WindowInsets.Type.statusBars()
            if ((hideMask and 2) != 0) hideTypes = hideTypes or WindowInsets.Type.navigationBars()
            else showTypes = showTypes or WindowInsets.Type.navigationBars()
            if ((hideMask and 4) != 0) hideTypes = hideTypes or WindowInsets.Type.captionBar()
            else showTypes = showTypes or WindowInsets.Type.captionBar()
            if (hideTypes != 0) controller.hide(hideTypes)
            if (showTypes != 0) controller.show(showTypes)
        }
    }

    @Suppress("DEPRECATION")
    private fun rawDisplayRotation(act: Activity): Int =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            act.display?.rotation ?: Surface.ROTATION_0
        } else {
            act.windowManager.defaultDisplay.rotation
        }

    private fun currentOrientationRequest(act: Activity): Int {
        val rotation = rawDisplayRotation(act)
        return when ((rotation + portraitRotationOffset(act, rotation)) and 3) {
            Surface.ROTATION_0 -> ActivityInfo.SCREEN_ORIENTATION_PORTRAIT
            Surface.ROTATION_90 -> ActivityInfo.SCREEN_ORIENTATION_LANDSCAPE
            Surface.ROTATION_180 -> ActivityInfo.SCREEN_ORIENTATION_REVERSE_PORTRAIT
            else -> ActivityInfo.SCREEN_ORIENTATION_REVERSE_LANDSCAPE
        }
    }

    private fun portraitRotationOffset(act: Activity, rotation: Int): Int {
        val naturalLandscape =
            ((rotation == Surface.ROTATION_0 || rotation == Surface.ROTATION_180) &&
                act.resources.configuration.orientation == Configuration.ORIENTATION_LANDSCAPE) ||
            ((rotation == Surface.ROTATION_90 || rotation == Surface.ROTATION_270) &&
                act.resources.configuration.orientation == Configuration.ORIENTATION_PORTRAIT)
        return if (naturalLandscape) 1 else 0
    }

    override fun onConfigurationChanged(newConfig: Configuration) {
        val act = activity
        if (act != null && proposedRotationListener != null) {
            proposedRotationOffset = portraitRotationOffset(act, rawDisplayRotation(act))
        }
        gravityRotation?.onConfigurationChanged()
    }

    @Deprecated("Deprecated in Java")
    override fun onLowMemory() {}

    override fun onActivityCreated(act: Activity, savedInstanceState: Bundle?) {}

    override fun onActivityStarted(act: Activity) {
        if (act === activity) gravityRotation?.onActivityStart()
    }

    override fun onActivityResumed(act: Activity) {}

    override fun onActivityPaused(act: Activity) {}

    override fun onActivityStopped(act: Activity) {
        if (act === activity) gravityRotation?.onActivityStop()
    }

    override fun onActivitySaveInstanceState(act: Activity, outState: Bundle) {}

    override fun onActivityDestroyed(act: Activity) {
        if (act === activity) {
            stopProposedRotation()
            stopGravityRotation()
        }
    }
}