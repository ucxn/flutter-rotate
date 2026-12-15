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
                    stopGravityRotation()
                    val act = activity ?: return
                    gravityRotation = GravityRotationMonitor.start(
                        act,
                        arguments as List<*>,
                        events,
                        { portraitRotationOffset(act, rawDisplayRotation(act)) },
                        { rawDisplayRotation(act) },
                    )
                }

                override fun onCancel(arguments: Any?) {
                    stopGravityRotation()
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
        detachActivity()
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        attachActivity(binding.activity)
    }

    override fun onDetachedFromActivity() {
        detachActivity()
    }

    private fun attachActivity(act: Activity) {
        detachActivity()
        activity = act
        application = act.application.also { app ->
            app.registerActivityLifecycleCallbacks(this)
            app.registerComponentCallbacks(this)
        }
    }

    private fun detachActivity() {
        stopProposedRotation()
        stopGravityRotation()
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
                gravityRotation?.updateConfig(call.arguments as List<*>)
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun startProposedRotation(events: EventChannel.EventSink) {
        stopProposedRotation()
        val act = activity ?: return
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE) return
        proposedRotationSink = events

        val rotationOffset = portraitRotationOffset(act, act.display?.rotation ?: Surface.ROTATION_0)
        val listener = IntConsumer { rotation ->
            proposedRotationSink?.success((rotation + rotationOffset) and 3)
        }
        proposedRotationListener = listener
        try {
            act.windowManager.addProposedRotationListener(act.mainExecutor, listener)
        } catch (_: Throwable) {
            stopProposedRotation()
        }
    }

    private fun stopProposedRotation() {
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
        proposedRotationSink = null
    }

    private fun stopGravityRotation() {
        val monitor = gravityRotation ?: return
        gravityRotation = null
        monitor.stop()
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
