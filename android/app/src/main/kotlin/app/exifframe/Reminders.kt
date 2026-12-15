package app.exifframe

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.SystemClock
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat

/// One local reminder about unsaved editor work.
///
/// Every schedule uses the same alarm and notification id, so a new request
/// replaces the old one. There is never more than one pending reminder.
object Reminders {
    const val CHANNEL_ID = "unsaved_work"
    const val NOTIFICATION_ID = 4103

    private const val REQUEST_SCHEDULE = 4104
    private const val REQUEST_OPEN = 4105

    /// True only while this process holds the editor that scheduled the
    /// reminder. Android may start a fresh process to deliver an alarm; that
    /// process has no editor, so the alarm is dropped instead of pointing at
    /// work that is gone.
    @Volatile
    private var liveInProcess = false

    fun createChannel(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = context.getSystemService(NotificationManager::class.java) ?: return
        if (manager.getNotificationChannel(CHANNEL_ID) != null) return
        val channel = NotificationChannel(
            CHANNEL_ID,
            "Unsaved work reminders",
            NotificationManager.IMPORTANCE_DEFAULT,
        ).apply {
            description = "A reminder to come back to a frame you have not saved."
        }
        manager.createNotificationChannel(channel)
    }

    fun canNotify(context: Context): Boolean {
        val app = context.applicationContext
        if (!NotificationManagerCompat.from(app).areNotificationsEnabled()) {
            return false
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = app.getSystemService(NotificationManager::class.java)
                ?.getNotificationChannel(CHANNEL_ID)
            if (channel != null &&
                channel.importance == NotificationManager.IMPORTANCE_NONE
            ) {
                return false
            }
        }
        return true
    }

    fun schedule(context: Context, delayMs: Long): Boolean {
        val app = context.applicationContext
        if (!canNotify(app)) return false
        createChannel(app)
        return try {
            val alarm = app.getSystemService(AlarmManager::class.java) ?: return false
            val pending = scheduleIntent(app)
            // Replace any older reminder with the same id.
            alarm.cancel(pending)
            val at = SystemClock.elapsedRealtime() + delayMs.coerceAtLeast(1000L)
            // Inexact wake-up needs no extra alarm permission and still fires
            // near the requested time while the phone is in Doze.
            alarm.setAndAllowWhileIdle(AlarmManager.ELAPSED_REALTIME_WAKEUP, at, pending)
            liveInProcess = true
            true
        } catch (_: Throwable) {
            liveInProcess = false
            false
        }
    }

    fun cancel(context: Context) {
        liveInProcess = false
        val app = context.applicationContext
        try {
            val alarm = app.getSystemService(AlarmManager::class.java)
            alarm?.cancel(scheduleIntent(app))
        } catch (_: Throwable) {
            // The alarm may already be gone.
        }
        try {
            NotificationManagerCompat.from(app).cancel(NOTIFICATION_ID)
        } catch (_: Throwable) {
            // The notification may already be gone.
        }
    }

    fun showIfLive(context: Context) {
        if (!liveInProcess) return
        show(context)
    }

    private fun show(context: Context) {
        val app = context.applicationContext
        if (!canNotify(app)) return
        createChannel(app)
        val open = Intent(app, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
        }
        val content = PendingIntent.getActivity(
            app,
            REQUEST_OPEN,
            open,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val notification = NotificationCompat.Builder(app, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_notification)
            .setContentTitle("Your frame is waiting")
            .setContentText("You left unsaved changes in EXIFolio. Come back and save your frame.")
            .setStyle(
                NotificationCompat.BigTextStyle()
                    .bigText("You left unsaved changes in EXIFolio. Come back and save your frame."),
            )
            .setPriority(NotificationCompat.PRIORITY_DEFAULT)
            .setAutoCancel(true)
            .setContentIntent(content)
            .build()
        try {
            NotificationManagerCompat.from(app).notify(NOTIFICATION_ID, notification)
        } catch (_: Throwable) {
            // A notification with no permission is dropped quietly.
        }
    }

    private fun scheduleIntent(context: Context): PendingIntent {
        val intent = Intent(context, ReminderReceiver::class.java)
        return PendingIntent.getBroadcast(
            context,
            REQUEST_SCHEDULE,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }
}
