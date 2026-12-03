package app.sakeenah.mobile.widgets

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.view.View
import android.widget.RemoteViews
import app.sakeenah.mobile.R
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider

class StreakWidgetProvider : HomeWidgetProvider() {
  private val dotIds =
      intArrayOf(
          R.id.streak_dot_1,
          R.id.streak_dot_2,
          R.id.streak_dot_3,
          R.id.streak_dot_4,
          R.id.streak_dot_5,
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
    val size = WidgetSizing.streak(appWidgetManager, widgetId)
    val layout =
        when (size) {
          WidgetSize.SMALL -> R.layout.widget_streak_small
          WidgetSize.MEDIUM -> R.layout.widget_streak
          WidgetSize.LARGE -> R.layout.widget_streak_large
        }
    val views = RemoteViews(context.packageName, layout)
    views.setOnClickPendingIntent(R.id.streak_root, WidgetIntents.open(context))

    val configured = snapshot?.configured == true
    views.setTextViewText(
        R.id.streak_current,
        if (configured) "${snapshot?.current ?: 0}" else "—",
    )

    if (size != WidgetSize.SMALL) {
      views.setTextViewText(
          R.id.streak_today,
          if (configured) {
            "اليوم: ${snapshot?.todayCount ?: 0} / ${snapshot?.goal ?: 5}"
          } else {
            "اضبط موقعك"
          },
      )
      views.setTextViewText(
          R.id.streak_best,
          if (configured) "أفضل سلسلة: ${snapshot?.best ?: 0}" else "",
      )
    }

    if (size == WidgetSize.LARGE) {
      views.setTextViewText(R.id.streak_hijri, snapshot?.hijri ?: "")
      val adhkar = snapshot?.adhkarCurrent ?: 0
      if (adhkar > 0) {
        views.setTextViewText(R.id.streak_adhkar, "أذكار: $adhkar")
        views.setViewVisibility(R.id.streak_adhkar, View.VISIBLE)
      } else {
        views.setViewVisibility(R.id.streak_adhkar, View.GONE)
      }
    }

    val done = if (configured) snapshot?.todayCount ?: 0 else 0
    val gold = context.getColor(R.color.widget_gold)
    val muted = context.getColor(R.color.widget_muted)
    for (index in dotIds.indices) {
      views.setTextViewText(dotIds[index], if (index < done) "●" else "○")
      views.setTextColor(dotIds[index], if (index < done) gold else muted)
    }

    appWidgetManager.updateAppWidget(widgetId, views)
  }
}
