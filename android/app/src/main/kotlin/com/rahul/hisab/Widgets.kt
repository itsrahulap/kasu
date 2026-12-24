package com.rahul.hisab

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.content.res.ColorStateList
import android.graphics.Color
import android.os.Build
import android.view.View
import android.widget.RemoteViews

abstract class KasuWidget(private val layout: Int) : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        val views = RemoteViews(context.packageName, layout)
        render(context, views, context.getSharedPreferences(PREFS, Context.MODE_PRIVATE))
        manager.updateAppWidget(ids, views)
    }

    abstract fun render(context: Context, views: RemoteViews, data: SharedPreferences)

    protected fun open(context: Context, views: RemoteViews, id: Int, action: String, code: Int) {
        val intent = Intent(context, MainActivity::class.java)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
            .putExtra(ACTION, action)
        views.setOnClickPendingIntent(id, PendingIntent.getActivity(context, code, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE))
    }

    companion object {
        const val PREFS = "widgets"
        const val ACTION = "kasu.action"

        fun refresh(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            for (widget in listOf(BalanceWidget(), AddWidget(), BudgetsWidget())) {
                val ids = manager.getAppWidgetIds(ComponentName(context, widget.javaClass))
                if (ids.isNotEmpty()) widget.onUpdate(context, manager, ids)
            }
        }
    }
}

class BalanceWidget : KasuWidget(R.layout.widget_balance) {
    override fun render(context: Context, views: RemoteViews, data: SharedPreferences) {
        views.setTextViewText(R.id.balance, data.getString("balance", "0₹"))
        views.setTextViewText(R.id.month, data.getString("month", "This month"))
        views.setTextViewText(R.id.spent, "↓ " + data.getString("spent", "0₹"))
        views.setTextViewText(R.id.income, "↑ " + data.getString("income", "0₹"))
        open(context, views, R.id.root, "home", 1)
        open(context, views, R.id.add, "expense", 2)
    }
}

class AddWidget : KasuWidget(R.layout.widget_add) {
    override fun render(context: Context, views: RemoteViews, data: SharedPreferences) {
        open(context, views, R.id.expense, "expense", 2)
        open(context, views, R.id.income, "income", 3)
        open(context, views, R.id.transfer, "transfer", 4)
    }
}

class BudgetsWidget : KasuWidget(R.layout.widget_budgets) {
    override fun render(context: Context, views: RemoteViews, data: SharedPreferences) {
        val count = data.getString("count", "0")!!.toInt()
        views.setTextViewText(R.id.title, if (count == 0) "No budgets yet" else "Budgets")
        val rows = listOf(
            listOf(R.id.row0, R.id.name0, R.id.left0, R.id.bar0),
            listOf(R.id.row1, R.id.name1, R.id.left1, R.id.bar1),
            listOf(R.id.row2, R.id.name2, R.id.left2, R.id.bar2),
        )
        rows.forEachIndexed { i, (row, name, left, bar) ->
            views.setViewVisibility(row, if (i < count) View.VISIBLE else View.GONE)
            if (i >= count) return@forEachIndexed
            val percent = data.getString("percent$i", "0")!!.toInt()
            views.setTextViewText(name, data.getString("name$i", ""))
            views.setTextViewText(left, data.getString("left$i", ""))
            views.setTextColor(left, Color.parseColor(if (percent > 100) "#E8644A" else "#31D07C"))
            views.setProgressBar(bar, 100, percent.coerceIn(0, 100), false)
            if (Build.VERSION.SDK_INT >= 31) {
                val color = data.getString("color$i", "#43A047")
                views.setColorStateList(bar, "setProgressTintList", ColorStateList.valueOf(Color.parseColor(color)))
            }
        }
        open(context, views, R.id.root, "budgets", 5)
    }
}
