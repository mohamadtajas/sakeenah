package app.sakeenah.mobile.widgets

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.os.SystemClock
import android.view.View
import android.widget.RemoteViews
import app.sakeenah.mobile.R
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider

class NextPrayerWidgetProvider : HomeWidgetProvider() {
  private val rowNames =
      intArrayOf(
          R.id.nrow_name_1,
          R.id.nrow_name_2,
          R.id.nrow_name_3,
          R.id.nrow_name_4,
          R.id.nrow_name_5,
      )
  private val rowTimes =
      intArrayOf(
          R.id.nrow_time_1,
          R.id.nrow_time_2,
          R.id.nrow_time_3,
          R.id.nrow_time_4,
          R.id.nrow_time_5,
      )
  private val rowChecks =
      intArrayOf(
          R.id.nrow_check_1,
          R.id.nrow_check_2,
          R.id.nrow_check_3,
          R.id.nrow_check_4,
          R.id.nrow_check_5,
      )

  override fun onUpdate(
      context: Context,
      appWidgetManager: AppWidgetManager,
      appWidgetIds: IntArray,
      widgetData: SharedPreferences,
  ) {
    val snapshot = WidgetData.read(widgetData)
    for (widgetId in appWidgetIds) {
      render(context, appWidgetManager, widgetId, snapshot)
    }
  }

  override fun onAppWidgetOptionsChanged(
      context: Context,
      appWidgetManager: AppWidgetManager,
      appWidgetId: Int,
      newOptions: android.os.Bundle,
  ) {
    render(
        context,
        appWidgetManager,
        appWidgetId,
        WidgetData.read(HomeWidgetPlugin.getData(context)),
    )
  }

  private fun render(
      context: Context,
      appWidgetManager: AppWidgetManager,
      widgetId: Int,
      snapshot: WidgetSnapshot?,
  ) {
    val size = WidgetSizing.nextPrayer(appWidgetManager, widgetId)
    val layout =
        when (size) {
          WidgetSize.SMALL -> R.layout.widget_next_prayer_small
          WidgetSize.MEDIUM -> R.layout.widget_next_prayer_medium
          WidgetSize.LARGE -> R.layout.widget_next_prayer_large
        }
    val views = RemoteViews(context.packageName, layout)
    views.setOnClickPendingIntent(R.id.next_root, WidgetIntents.open(context))

    val configured = snapshot?.configured == true
    val next = snapshot?.takeIf { configured }?.next()
    val day = snapshot?.takeIf { configured }?.todayDay()
    if (next == null || day == null) {
      views.setTextViewText(R.id.next_label, "افتح التطبيق")
      views.setTextViewText(R.id.next_name, "—")
      views.setTextViewText(R.id.next_time, "")
      views.setTextViewText(R.id.next_button, "فتح")
      views.setOnClickPendingIntent(R.id.next_button, WidgetIntents.open(context))
      if (size != WidgetSize.SMALL) {
        views.setTextViewText(R.id.next_hijri, "")
        views.setViewVisibility(R.id.next_countdown, View.GONE)
      }
      if (size == WidgetSize.LARGE) {
        views.setTextViewText(R.id.next_progress, "")
      }
      appWidgetManager.updateAppWidget(widgetId, views)
      return
    }

    val prayer = next.second
    views.setTextViewText(R.id.next_label, "الصلاة القادمة")
    views.setTextViewText(R.id.next_name, prayer.name)
    views.setTextViewText(R.id.next_time, prayer.time)

    if (size != WidgetSize.SMALL) {
      views.setTextViewText(R.id.next_hijri, day.hijri)
      val remaining = prayer.at - System.currentTimeMillis()
      if (remaining > 0) {
        views.setChronometerCountDown(R.id.next_countdown, true)
        views.setChronometer(
            R.id.next_countdown,
            SystemClock.elapsedRealtime() + remaining,
            "بعد %s",
            true,
        )
      } else {
        views.setViewVisibility(R.id.next_countdown, View.GONE)
      }
    }

    if (size == WidgetSize.LARGE) {
      views.setTextViewText(R.id.next_progress, "${day.prayers.count { it.done }}/5")
      for (index in rowNames.indices) {
        val row = day.prayers.getOrNull(index)
        views.setTextViewText(rowNames[index], row?.name ?: "")
        views.setTextViewText(rowTimes[index], row?.time ?: "")
        views.setTextViewText(rowChecks[index], if (row?.done == true) "✓" else "")
      }
    }

    val due = snapshot?.lastDue()
    when {
      due == null -> {
        views.setTextViewText(R.id.next_button, "—")
        views.setOnClickPendingIntent(R.id.next_button, WidgetIntents.open(context))
      }
      due.second.done -> {
        views.setTextViewText(R.id.next_button, "تم")
        views.setOnClickPendingIntent(R.id.next_button, WidgetIntents.open(context))
      }
      else -> {
        views.setTextViewText(R.id.next_button, "صليت")
        views.setOnClickPendingIntent(
            R.id.next_button,
            WidgetIntents.prayed(context, due.first, due.second),
        )
      }
    }

    appWidgetManager.updateAppWidget(widgetId, views)
  }
}
