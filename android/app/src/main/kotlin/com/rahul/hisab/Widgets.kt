package com.rahul.hisab

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Path
import android.graphics.PointF
import android.graphics.RectF
import android.graphics.Shader
import android.graphics.Typeface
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
            for (widget in listOf(BalanceWidget(), BudgetsWidget())) {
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
        val values = data.getString("spark", "")!!.split(",").mapNotNull { it.toFloatOrNull() }
        views.setImageViewBitmap(R.id.spark, wave(values))
        open(context, views, R.id.root, "home", 1)
    }

    private fun wave(values: List<Float>): Bitmap {
        val width = 720f
        val height = 200f
        val bitmap = Bitmap.createBitmap(width.toInt(), height.toInt(), Bitmap.Config.ARGB_8888)
        if (values.size < 2) return bitmap
        val low = values.min()
        val range = (values.max() - low).takeIf { it > 0 } ?: 1f
        val points = values.mapIndexed { i, v -> PointF(width * i / (values.size - 1), height - 24 - (v - low) / range * (height - 48)) }
        val line = Path().apply {
            moveTo(points[0].x, points[0].y)
            points.zipWithNext { a, b ->
                val middle = (a.x + b.x) / 2
                cubicTo(middle, a.y, middle, b.y, b.x, b.y)
            }
        }
        val area = Path(line).apply {
            lineTo(width, height)
            lineTo(0f, height)
            close()
        }
        val canvas = Canvas(bitmap)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        paint.shader = LinearGradient(0f, 0f, 0f, height, 0x66FFFFFF, 0x00FFFFFF, Shader.TileMode.CLAMP)
        canvas.drawPath(area, paint)
        paint.shader = null
        paint.style = Paint.Style.STROKE
        paint.strokeWidth = 6f
        paint.strokeCap = Paint.Cap.ROUND
        paint.color = Color.WHITE
        canvas.drawPath(line, paint)
        return bitmap
    }
}

class BudgetsWidget : KasuWidget(R.layout.widget_budgets) {
    override fun render(context: Context, views: RemoteViews, data: SharedPreferences) {
        val count = data.getString("count", "0")!!.toInt()
        views.setTextViewText(R.id.title, if (count == 0) "No budgets yet" else "Budgets")
        views.setTextViewText(R.id.month, data.getString("month", "This month"))
        val columns = listOf(
            listOf(R.id.col0, R.id.ring0, R.id.name0, R.id.left0),
            listOf(R.id.col1, R.id.ring1, R.id.name1, R.id.left1),
            listOf(R.id.col2, R.id.ring2, R.id.name2, R.id.left2),
        )
        columns.forEachIndexed { i, (column, ring, name, left) ->
            views.setViewVisibility(column, if (i < count) View.VISIBLE else View.GONE)
            if (i >= count) return@forEachIndexed
            val percent = data.getString("percent$i", "0")!!.toInt()
            views.setTextViewText(name, data.getString("name$i", ""))
            views.setTextViewText(left, data.getString("left$i", ""))
            views.setTextColor(left, Color.parseColor(if (data.getString("over$i", "0") == "1") "#FF7A5C" else "#A9ABB4"))
            views.setImageViewBitmap(ring, ring(percent, Color.parseColor(data.getString("color$i", "#43A047"))))
        }
        open(context, views, R.id.root, "budgets", 5)
    }

    private fun ring(percent: Int, color: Int): Bitmap {
        val size = 220f
        val stroke = 22f
        val bitmap = Bitmap.createBitmap(size.toInt(), size.toInt(), Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        val bounds = RectF(stroke / 2, stroke / 2, size - stroke / 2, size - stroke / 2)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = stroke
            strokeCap = Paint.Cap.ROUND
            this.color = color
            alpha = 45
        }
        canvas.drawArc(bounds, 0f, 360f, false, paint)
        paint.alpha = 255
        if (percent > 0) canvas.drawArc(bounds, -90f, 3.6f * percent.coerceAtMost(100), false, paint)
        val text = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            this.color = Color.WHITE
            textSize = 54f
            textAlign = Paint.Align.CENTER
            typeface = Typeface.create("sans-serif-medium", Typeface.NORMAL)
        }
        canvas.drawText("$percent%", size / 2, size / 2 - (text.ascent() + text.descent()) / 2, text)
        return bitmap
    }
}
