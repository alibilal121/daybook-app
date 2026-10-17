package com.erydu.book

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val sensorManager by lazy { getSystemService(Context.SENSOR_SERVICE) as SensorManager }
    private var stepListener: SensorEventListener? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.erydu.book/steps")
            .setMethodCallHandler { _, result -> result.notImplemented() }
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "com.erydu.book/steps_events")
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    onCancel(null)
                    val sensor = sensorManager.getDefaultSensor(Sensor.TYPE_STEP_COUNTER)
                    if (sensor == null) {
                        events?.error("steps_unavailable", "Step counter sensor unavailable", null)
                        return
                    }
                    stepListener = object : SensorEventListener {
                        override fun onSensorChanged(event: SensorEvent) {
                            events?.success(event.values[0].toInt())
                        }
                        override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
                    }
                    sensorManager.registerListener(stepListener, sensor, SensorManager.SENSOR_DELAY_NORMAL)
                }
                override fun onCancel(arguments: Any?) {
                    stepListener?.let { sensorManager.unregisterListener(it) }
                    stepListener = null
                }
            })
    }

    override fun onDestroy() {
        stepListener?.let { sensorManager.unregisterListener(it) }
        stepListener = null
        super.onDestroy()
    }
}
