package app.exifframe

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/// Posts the reminder when the scheduled alarm fires.
class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        Reminders.showIfLive(context)
    }
}
