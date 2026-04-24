package com.example.fitness_tracker

import android.app.*
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import android.os.IBinder
import android.util.Log
import android.widget.RemoteViews
import androidx.core.app.NotificationCompat
import java.text.SimpleDateFormat
import java.util.*

class StepCounterService : Service(), SensorEventListener {

    private lateinit var sensorManager: SensorManager
    private var stepCounterSensor: Sensor? = null
    private lateinit var prefs: SharedPreferences
    
    private val NOTIFICATION_ID = 1001
    private val CHANNEL_ID = "step_tracking_channel"
    
    private var stepsAtStartOfDay = -1f
    private var currentSteps = 0
    private var dailyGoal = 10000
    private var isPaused = false
    private var lastTotalSteps = 0f

    override fun onCreate() {
        super.onCreate()
        sensorManager = getSystemService(Context.SENSOR_SERVICE) as SensorManager
        stepCounterSensor = sensorManager.getDefaultSensor(Sensor.TYPE_STEP_COUNTER)
        prefs = getSharedPreferences("HomeWidgetPreferences", Context.MODE_PRIVATE)
        
        loadData()
        createNotificationChannel()
        
        try {
            startForegroundServiceSafe()
        } catch (e: Exception) {
            Log.e("StepCounterService", "Failed to start foreground service: ${e.message}")
        }
        
        registerSensor()
    }

    private fun startForegroundServiceSafe() {
        val notification = buildNotification()
        
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) { // Android 14+
            val hasHealthPermission = checkSelfPermission(android.Manifest.permission.FOREGROUND_SERVICE_HEALTH) == android.content.pm.PackageManager.PERMISSION_GRANTED
            val hasActivityPermission = checkSelfPermission(android.Manifest.permission.ACTIVITY_RECOGNITION) == android.content.pm.PackageManager.PERMISSION_GRANTED
            
            if (hasHealthPermission && hasActivityPermission) {
                // Must specify type for Android 14+ if using health features
                startForeground(
                    NOTIFICATION_ID, 
                    notification, 
                    android.content.pm.ServiceInfo.FOREGROUND_SERVICE_TYPE_HEALTH
                )
            } else {
                // Fallback to regular foreground service if permissions missing (though might still be restricted on 14+)
                // On 14+, starting without a required type might lead to restricted background access but avoids the crash
                startForeground(NOTIFICATION_ID, notification)
            }
        } else {
            // Android 13 and below
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    private fun loadData() {
        val today = getTodayDate()
        val savedDate = prefs.getString("last_reset_date", "")
        
        if (savedDate != today) {
            // New day reset
            stepsAtStartOfDay = -1f // Will be set on first sensor event
            prefs.edit().putString("last_reset_date", today).apply()
            prefs.edit().putFloat("steps_baseline", stepsAtStartOfDay).apply()
            prefs.edit().putInt("current_steps", 0).apply()
            currentSteps = 0
        } else {
            stepsAtStartOfDay = getSafeFloat("steps_baseline", -1f)
            currentSteps = prefs.getInt("current_steps", 0)
        }
        
        dailyGoal = prefs.getInt("daily_goal", 10000)
    }

    private fun registerSensor() {
        stepCounterSensor?.let {
            sensorManager.registerListener(this, it, SensorManager.SENSOR_DELAY_UI)
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            "ACTION_PAUSE" -> {
                isPaused = true
                sensorManager.unregisterListener(this)
                updateNotification()
            }
            "ACTION_RESUME" -> {
                isPaused = false
                registerSensor()
                updateNotification()
            }
            "ACTION_OPEN_APP" -> {
                val launchIntent = packageManager.getLaunchIntentForPackage(packageName)
                launchIntent?.flags = Intent.FLAG_ACTIVITY_NEW_TASK
                startActivity(launchIntent)
            }
            "ACTION_UPDATE_GOAL" -> {
                dailyGoal = prefs.getInt("daily_goal", 10000)
                updateNotification()
                updateWidget()
            }
            "ACTION_UPDATE_STEPS" -> {
                currentSteps = prefs.getInt("current_steps", 0)
                // Sync baseline if we have a valid sensor reading
                if (lastTotalSteps > 0f) {
                    stepsAtStartOfDay = lastTotalSteps - currentSteps
                    prefs.edit().putFloat("steps_baseline", stepsAtStartOfDay).apply()
                }
                updateNotification()
                updateWidget()
            }
            "ACTION_REFRESH" -> {
                loadData()
                updateNotification()
            }
        }
        return START_STICKY
    }

    override fun onSensorChanged(event: SensorEvent?) {
        if (event?.sensor?.type == Sensor.TYPE_STEP_COUNTER) {
            val totalStepsSinceBoot = event.values[0]
            lastTotalSteps = totalStepsSinceBoot
            prefs.edit().putFloat("last_sensor_value", lastTotalSteps).apply()
            
            if (stepsAtStartOfDay == -1f) {
                // First event of the day
                stepsAtStartOfDay = totalStepsSinceBoot
                prefs.edit().putFloat("steps_baseline", stepsAtStartOfDay).apply()
            }

            // Midnight check (if service runs through midnight)
            val today = getTodayDate()
            val savedDate = prefs.getString("last_reset_date", "")
            if (savedDate != today) {
                stepsAtStartOfDay = totalStepsSinceBoot
                prefs.edit().putString("last_reset_date", today).apply()
                prefs.edit().putFloat("steps_baseline", stepsAtStartOfDay).apply()
                currentSteps = 0
            } else {
                currentSteps = (totalStepsSinceBoot - stepsAtStartOfDay).toInt()
                if (currentSteps < 0) {
                    // Device rebooted, baseline is reset to 0 in system
                    stepsAtStartOfDay = 0f
                    currentSteps = totalStepsSinceBoot.toInt()
                    prefs.edit().putFloat("steps_baseline", stepsAtStartOfDay).apply()
                }
            }
            
            prefs.edit().putInt("current_steps", currentSteps).apply()
            updateNotification()
            updateWidget()
        }
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}

    private fun updateNotification() {
        val notificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        try {
            notificationManager.notify(NOTIFICATION_ID, buildNotification())
        } catch (e: Exception) {
            Log.e("StepCounterService", "Update notification failed: ${e.message}")
        }
    }

    private fun getSafeFloat(key: String, default: Float): Float {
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

    private fun getDynamicMessage(): String {
        if (currentSteps == 0) return "Let’s get moving 🚶"
        
        val hour = Calendar.getInstance().get(Calendar.HOUR_OF_DAY)
        return when {
            hour in 5..11 -> "Start your day strong 💪"
            hour in 17..22 -> "Almost there, keep going!"
            hour in 12..16 -> "Keep up the pace! ⚡"
            else -> "Every step counts! ✨"
        }
    }

    private fun buildNotification(): Notification {
        val stepText = String.format("%,d steps", currentSteps)
        val goalText = "Goal: ${String.format("%,d", dailyGoal)}"
        val percentage = if (dailyGoal > 0) Math.min(currentSteps * 100 / dailyGoal, 100) else 0
        
        // Progress message logic
        val progressMessage = when {
            percentage >= 100 -> "Goal smashed 🎉"
            percentage >= 80 -> "Almost there 🔥"
            percentage >= 50 -> "Good progress 💪"
            else -> "Let’s get moving 🚶"
        }

        // Stats for expanded view
        val distanceKm = currentSteps * 0.000762f
        val calories = (currentSteps * 0.04f).toInt()
        val expandedText = "👣 Steps Today: ${String.format("%,d", currentSteps)}\n" +
                          "🎯 Goal: ${String.format("%,d", dailyGoal)} ($percentage%)\n\n" +
                          "🔥 Calories: $calories kcal\n" +
                          "📏 Distance: ${String.format("%.2f", distanceKm)} km\n\n" +
                          "$progressMessage"

        val mainIntent = packageManager.getLaunchIntentForPackage(packageName)
        val openPendingIntent = PendingIntent.getActivity(
            this, 0, mainIntent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val builder = NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_steps)
            .setContentTitle(stepText)
            .setContentText("$goalText • $percentage%")
            .setStyle(NotificationCompat.BigTextStyle().bigText(expandedText))
            .setProgress(100, percentage, false)
            .setContentIntent(openPendingIntent)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setSilent(true)
            .setShowWhen(false)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            builder.setForegroundServiceBehavior(NotificationCompat.FOREGROUND_SERVICE_IMMEDIATE)
        }

        return builder.build()
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val name = "Step Tracking"
            val descriptionText = "Shows real-time step count"
            val importance = NotificationManager.IMPORTANCE_LOW 
            val channel = NotificationChannel(CHANNEL_ID, name, importance).apply {
                description = descriptionText
                setShowBadge(false)
                enableLights(false)
                enableVibration(false)
                setSound(null, null)
            }
            val notificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            notificationManager.createNotificationChannel(channel)
        }
    }

    private fun getTodayDate(): String {
        return SimpleDateFormat("yyyy-MM-dd", Locale.getDefault()).format(Date())
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        sensorManager.unregisterListener(this)
        super.onDestroy()
    }
}
