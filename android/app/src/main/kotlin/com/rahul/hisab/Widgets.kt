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
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews

abstract class KasuWidget(private val layout: Int) : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        val data = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        for (id in ids) {
            val options = manager.getAppWidgetOptions(id)
            val views = RemoteViews(context.packageName, layout)
            render(context, views, data, options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 250), options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 150))
            manager.updateAppWidget(id, views)
        }
    }

    override fun onAppWidgetOptionsChanged(context: Context, manager: AppWidgetManager, id: Int, options: Bundle) =
        onUpdate(context, manager, intArrayOf(id))

    abstract fun render(context: Context, views: RemoteViews, data: SharedPreferences, width: Int, height: Int)

    protected fun show(views: RemoteViews, id: Int, visible: Boolean) = views.setViewVisibility(id, if (visible) View.VISIBLE else View.GONE)

    protected fun pad(context: Context, views: RemoteViews, id: Int, side: Int, top: Int, bottom: Int) {
        val density = context.resources.displayMetrics.density
        views.setViewPadding(id, (side * density).toInt(), (top * density).toInt(), (side * density).toInt(), (bottom * density).toInt())
    }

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
            for (widget in listOf(BalanceWidget(), BudgetsWidget(), CardsWidget())) {
                val ids = manager.getAppWidgetIds(ComponentName(context, widget.javaClass))
                if (ids.isNotEmpty()) widget.onUpdate(context, manager, ids)
            }
        }
    }
}

class BalanceWidget : KasuWidget(R.layout.widget_balance) {
    override fun render(context: Context, views: RemoteViews, data: SharedPreferences, width: Int, height: Int) {
        views.setTextViewText(R.id.balance, data.getString("balance", "0₹"))
        views.setTextViewText(R.id.month, data.getString("month", "This month"))
        views.setTextViewText(R.id.spent, "↓ " + data.getString("spent", "0₹"))
        views.setTextViewText(R.id.income, "↑ " + data.getString("income", "0₹"))
        val values = data.getString("spark", "")!!.split(",").mapNotNull { it.toFloatOrNull() }
        views.setImageViewBitmap(R.id.spark, wave(values))
        show(views, R.id.pills, height >= 130)
        show(views, R.id.spark, height >= 100)
        show(views, R.id.month, width >= 220)
        show(views, R.id.income, width >= 220)
        pad(context, views, R.id.content, 0, if (height >= 100) 14 else 6, if (height >= 100) 12 else 6)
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
    override fun render(context: Context, views: RemoteViews, data: SharedPreferences, width: Int, height: Int) {
        val count = data.getString("count", "0")!!.toInt()
        views.setTextViewText(R.id.title, if (count == 0) "No budgets yet" else "Budgets")
        views.setTextViewText(R.id.month, data.getString("month", "This month"))
        val shown = count.coerceAtMost(if (width < 200) 1 else if (width < 290) 2 else 3)
        show(views, R.id.header, height >= 130 || count == 0)
        show(views, R.id.month, width >= 200)
        pad(context, views, R.id.root, if (width >= 200) 12 else 6, if (height >= 130) 14 else 6, if (height >= 130) 14 else 6)
        val columns = listOf(
            listOf(R.id.col0, R.id.ring0, R.id.name0, R.id.left0),
            listOf(R.id.col1, R.id.ring1, R.id.name1, R.id.left1),
            listOf(R.id.col2, R.id.ring2, R.id.name2, R.id.left2),
        )
        columns.forEachIndexed { i, (column, ring, name, left) ->
            show(views, column, i < shown)
            if (i >= shown) return@forEachIndexed
            show(views, left, height >= 90)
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

class CardsWidget : KasuWidget(R.layout.widget_cards) {
    override fun render(context: Context, views: RemoteViews, data: SharedPreferences, width: Int, height: Int) {
        val dues = data.getString("dues", "0")!!.toInt()
        val title = when {
            data.getString("cards", "0") == "0" -> "No credit cards yet"
            dues == 0 -> "No card dues"
            else -> "Card dues"
        }
        views.setTextViewText(R.id.title, title)
        views.setTextViewText(R.id.total, data.getString("dueTotal", "0₹"))
        val shown = dues.coerceAtMost(if (height < 110) 1 else if (height < 165) 2 else 3)
        val narrow = width < 180
        show(views, R.id.header, height >= 110 || dues == 0)
        show(views, R.id.total, dues > 0 && !narrow)
        pad(context, views, R.id.root, if (narrow) 8 else 14, if (height >= 110) 12 else 4, if (height >= 110) 12 else 4)
        val rows = listOf(
            listOf(R.id.row0, R.id.dueName0, R.id.dueWhen0, R.id.dueAmount0),
            listOf(R.id.row1, R.id.dueName1, R.id.dueWhen1, R.id.dueAmount1),
            listOf(R.id.row2, R.id.dueName2, R.id.dueWhen2, R.id.dueAmount2),
        )
        rows.forEachIndexed { i, (row, name, due, amount) ->
            show(views, row, i < shown)
            if (i >= shown) return@forEachIndexed
            val owed = data.getString("dueAmount$i", "")!!
            val date = data.getString("dueWhen$i", "")!!
            views.setTextViewText(name, data.getString("dueName$i", ""))
            views.setTextViewText(due, if (narrow) "$owed · $date" else date)
            views.setTextColor(due, Color.parseColor(if (data.getString("dueSoon$i", "0") == "1") "#FF7A5C" else "#A9ABB4"))
            views.setTextViewText(amount, owed)
            show(views, amount, !narrow)
        }
        open(context, views, R.id.root, "cards", 9)
    }
}
