package app.sakeenah.mobile.widgets

import android.appwidget.AppWidgetManager

internal enum class WidgetSize { SMALL, MEDIUM, LARGE }

/** Maps a widget's grid size to one of the layouts it ships. */
internal object WidgetSizing {
  fun nextPrayer(manager: AppWidgetManager, id: Int): WidgetSize {
    val options = manager.getAppWidgetOptions(id)
    val width = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0)
    val height = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 0)
    return when {
      height >= 160 && width >= 200 -> WidgetSize.LARGE
      width >= 200 -> WidgetSize.MEDIUM
      else -> WidgetSize.SMALL
    }
  }

  fun prayerTimes(manager: AppWidgetManager, id: Int): WidgetSize {
    val options = manager.getAppWidgetOptions(id)
    val width = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0)
    val height = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 0)
    return when {
      height >= 220 && width >= 200 -> WidgetSize.LARGE
      height >= 120 -> WidgetSize.MEDIUM
      else -> WidgetSize.SMALL
    }
  }

  fun streak(manager: AppWidgetManager, id: Int): WidgetSize {
    val options = manager.getAppWidgetOptions(id)
    val width = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0)
    val height = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 0)
    return when {
      width < 140 || height < 150 -> WidgetSize.SMALL
      width >= 220 && height >= 220 -> WidgetSize.LARGE
      else -> WidgetSize.MEDIUM
    }
  }
}
