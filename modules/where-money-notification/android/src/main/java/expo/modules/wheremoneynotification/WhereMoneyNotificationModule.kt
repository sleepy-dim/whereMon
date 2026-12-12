package expo.modules.wheremoneynotification

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.widget.RemoteViews
import androidx.core.app.NotificationCompat
import expo.modules.kotlin.modules.Module
import expo.modules.kotlin.modules.ModuleDefinition

class WhereMoneyNotificationModule : Module() {

  override fun definition() = ModuleDefinition {
    Name("WhereMoneyNotification")

    Function("showPersistentNotification") {
      val context = appContext.reactContext
      if (context != null) {
        val notificationManager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val channelId = "persistent_custom_v1"
        
        // Create channel
        val channel = NotificationChannel(
          channelId,
          "Silent Updates",
          NotificationManager.IMPORTANCE_LOW
        ).apply {
          description = "Notifications that appear in the tray without a banner or sound."
          setSound(null, null)
          enableVibration(false)
          setShowBadge(false)
        }
        notificationManager.createNotificationChannel(channel)

        // RemoteViews for the custom layout
        val remoteViews = RemoteViews(context.packageName, R.layout.custom_notification)

        // Intent for clicking the whole notification (opens app normally)
        val defaultIntent = Intent(Intent.ACTION_VIEW, Uri.parse("wheremoney://")).apply {
          flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK
        }
        val defaultPendingIntent = PendingIntent.getActivity(
          context, 0, defaultIntent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        // Intent for Home Button
        val homeIntent = Intent(Intent.ACTION_VIEW, Uri.parse("wheremoney://")).apply {
          flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK
        }
        val homePendingIntent = PendingIntent.getActivity(
          context, 1, homeIntent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        
        // Intent for + Income Button
        val incomeIntent = Intent(Intent.ACTION_VIEW, Uri.parse("wheremoney://?action=add-income")).apply {
          flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK
        }
        val incomePendingIntent = PendingIntent.getActivity(
          context, 2, incomeIntent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        // Intent for + Expense Button
        val expenseIntent = Intent(Intent.ACTION_VIEW, Uri.parse("wheremoney://?action=add-expense")).apply {
          flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK
        }
        val expensePendingIntent = PendingIntent.getActivity(
          context, 3, expenseIntent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        // Bind intents to views
        remoteViews.setOnClickPendingIntent(R.id.btn_home, homePendingIntent)
        remoteViews.setOnClickPendingIntent(R.id.btn_income, incomePendingIntent)
        remoteViews.setOnClickPendingIntent(R.id.btn_expense, expensePendingIntent)

        // Build the notification
        val notification = NotificationCompat.Builder(context, channelId)
          .setSmallIcon(R.drawable.m) // Use the panda logo for the status bar
          .setLargeIcon(android.graphics.Bitmap.createBitmap(1, 1, android.graphics.Bitmap.Config.ALPHA_8)) // Forced transparent icon to block auto-injection
          .setCustomContentView(remoteViews) // Collapsed layout
          .setCustomBigContentView(remoteViews) // Expanded layout (same)
          .setOngoing(true) // Persistent
          .setPriority(NotificationCompat.PRIORITY_LOW)
          .setContentIntent(defaultPendingIntent)
          .build()

        notificationManager.notify(777, notification)
      }
    }

    Function("clearPersistentNotification") {
      val context = appContext.reactContext
      if (context != null) {
        val notificationManager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        notificationManager.cancel(777)
      }
    }
  }
}
