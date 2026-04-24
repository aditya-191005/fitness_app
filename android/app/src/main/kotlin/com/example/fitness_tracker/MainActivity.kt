package com.example.fitness_tracker

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterFragmentActivity() {
    private val CHANNEL = "com.example.fitness_tracker/step_tracker"
    private val PREFS_NAME = "HomeWidgetPreferences"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "startStepTracking" -> {
                    startStepService()
                    result.success(true)
                }
                "stopStepTracking" -> {
                    stopStepService()
                    result.success(true)
                }
                "updateGoal" -> {
                    val goal = call.argument<Int>("goal") ?: 10000
                    updateGoal(goal)
                    result.success(true)
                }
                "getSteps" -> {
                    val steps = getSteps()
                    result.success(steps)
                }
                "getRawSteps" -> {
                    val rawSteps = getRawSteps()
                    result.success(rawSteps)
                }
                "setSteps" -> {
                    val steps = call.argument<Int>("steps") ?: 0
                    setSteps(steps)
                    result.success(true)
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
    }

    private fun startStepService() {
        val intent = Intent(this, StepCounterService::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            startForegroundService(intent)
        } else {
            startService(intent)
        }
    }

    private fun stopStepService() {
        val intent = Intent(this, StepCounterService::class.java)
        stopService(intent)
    }

    private fun updateGoal(goal: Int) {
        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        prefs.edit().putInt("daily_goal", goal).apply()
        
        val intent = Intent(this, StepCounterService::class.java).apply {
            action = "ACTION_UPDATE_GOAL"
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            startForegroundService(intent)
        } else {
            startService(intent)
        }
        updateWidget()
    }

    private fun getSteps(): Int {
        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        return prefs.getInt("current_steps", 0)
    }

    private fun getRawSteps(): Float {
        return getSafeFloat("last_sensor_value", 0f)
    }

    private fun setSteps(steps: Int) {
        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        prefs.edit().putInt("current_steps", steps).apply()
        
        val intent = Intent(this, StepCounterService::class.java).apply {
            action = "ACTION_UPDATE_STEPS"
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            startForegroundService(intent)
        } else {
            startService(intent)
        }
        updateWidget()
    }

    private fun getSafeFloat(key: String, default: Float): Float {
        val prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val value = prefs.all[key] ?: return default
        return when (value) {
            is Float -> value
            is Int -> value.toFloat()
            is Long -> value.toFloat()
            is Double -> value.toFloat()
            else -> default
        }
    }

    private fun updateWidget() {
        val intent = Intent(this, StepsWidgetProvider::class.java).apply {
            action = AppWidgetManager.ACTION_APPWIDGET_UPDATE
        }
        val ids = AppWidgetManager.getInstance(this).getAppWidgetIds(
            ComponentName(this, StepsWidgetProvider::class.java)
        )
        intent.putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
        sendBroadcast(intent)
    }
}
