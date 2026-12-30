package com.paike.paike_assistant

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.widget.RemoteViews
import java.util.Calendar

/** iOS 视觉语言风格的节假日倒计时桌面小组件。 */
class HolidayWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        for (id in appWidgetIds) {
            updateOne(context, appWidgetManager, id)
        }
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle?,
    ) {
        updateOne(context, appWidgetManager, appWidgetId)
    }

    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            Intent.ACTION_DATE_CHANGED,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED,
            Intent.ACTION_BOOT_COMPLETED -> updateAll(context)
            else -> super.onReceive(context, intent)
        }
    }

    companion object {
        const val PREFS_NAME = "holiday_widget_prefs"

        fun updateAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, HolidayWidgetProvider::class.java),
            )
            for (id in ids) updateOne(context, manager, id)
        }

        private fun updateOne(
            context: Context,
            manager: AppWidgetManager,
            appWidgetId: Int,
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val options = manager.getAppWidgetOptions(appWidgetId)
            val minWidth = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 250)
            val minHeight = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 130)
            val isSmall = minWidth < 180 || minHeight < 120
            val layout = if (isSmall) {
                R.layout.widget_holiday_small
            } else {
                R.layout.widget_holiday
            }
            val views = RemoteViews(context.packageName, layout)
            views.setImageViewResource(R.id.widget_bg, R.drawable.widget_holiday_bg)

            val name = prefs.getString("name", "").orEmpty()
            val year = prefs.getInt("target_year", 0)
            if (name.isEmpty() || year == 0) {
                views.setTextViewText(R.id.widget_title, "即将到来")
                views.setTextViewText(R.id.widget_date, "打开排课助手同步")
                views.setTextViewText(R.id.widget_countdown, "--")
                views.setTextViewText(R.id.widget_unit, "天后")
                views.setTextViewText(R.id.widget_footer, "距离下一个节假日")
            } else {
                val days = daysUntil(
                    year,
                    prefs.getInt("target_month", 1),
                    prefs.getInt("target_day", 1),
                )
                views.setTextViewText(R.id.widget_title, name)
                val dateLabel = prefs.getString("date_label", "").orEmpty()
                val lunarLabel = prefs.getString("lunar_label", "").orEmpty()
                val displayDate = if (isSmall) {
                    lunarLabel.ifEmpty { dateLabel }
                } else {
                    listOf(dateLabel, lunarLabel)
                        .filter { it.isNotEmpty() }
                        .joinToString(" · ")
                }
                views.setTextViewText(R.id.widget_date, displayDate)
                views.setTextViewText(
                    R.id.widget_countdown,
                    if (days == 0) "今天" else days.toString(),
                )
                views.setTextViewText(
                    R.id.widget_unit,
                    if (days == 0) "节日快乐" else "天后",
                )
                views.setTextViewText(R.id.widget_footer, buildFooter(prefs, days, isSmall))
            }

            // 与桌面图标使用同一个启动入口，重复点击时复用现有任务和顶部 Activity。
            val launch = Intent.makeMainActivity(ComponentName(context, MainActivity::class.java)).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            }
            var flags = PendingIntent.FLAG_UPDATE_CURRENT
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                flags = flags or PendingIntent.FLAG_IMMUTABLE
            }
            views.setOnClickPendingIntent(
                R.id.widget_root,
                PendingIntent.getActivity(context, 0, launch, flags),
            )
            manager.updateAppWidget(appWidgetId, views)
        }

        private fun buildFooter(
            prefs: android.content.SharedPreferences,
            days: Int,
            compact: Boolean,
        ): String {
            val name = prefs.getString("name", "").orEmpty()
            if (days == 0) return if (compact) "$name 快乐" else "$name 快乐 · 点击打开排课"
            val nextName = prefs.getString("next_name", "").orEmpty()
            val nextYear = prefs.getInt("next_year", 0)
            if (nextName.isEmpty() || nextYear == 0) {
                return if (compact) "" else "距离 $name · 点击打开排课"
            }
            val nextDays = daysUntil(
                nextYear,
                prefs.getInt("next_month", 1),
                prefs.getInt("next_day", 1),
            )
            val suffix = if (nextDays <= 0) "今天" else "$nextDays 天"
            return if (compact) "$nextName · $suffix" else "下一个：$nextName · $suffix"
        }

        /** 按自然日计算倒计时，避免时分秒造成偏差。 */
        private fun daysUntil(year: Int, month: Int, day: Int): Int {
            val today = Calendar.getInstance().apply {
                set(Calendar.HOUR_OF_DAY, 0)
                set(Calendar.MINUTE, 0)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
            }
            val target = Calendar.getInstance().apply {
                clear()
                set(year, month - 1, day)
            }
            return Math.round((target.timeInMillis - today.timeInMillis) / 86_400_000.0).toInt()
        }
    }
}
