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
import java.util.Calendar
import java.util.TimeZone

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
        pad(context, views, R.id.root, 14, if (height >= 100) 14 else 6, if (height >= 100) 14 else 6)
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
        paint.shader = LinearGradient(0f, 0f, 0f, height, 0x667C4DFF, 0x007C4DFF, Shader.TileMode.CLAMP)
        canvas.drawPath(area, paint)
        paint.shader = LinearGradient(0f, 0f, width, 0f, 0xFF8B6CFF.toInt(), 0xFF17BEBB.toInt(), Shader.TileMode.CLAMP)
        paint.style = Paint.Style.STROKE
        paint.strokeWidth = 6f
        paint.strokeCap = Paint.Cap.ROUND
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
        val glyphs = Typeface.createFromAsset(context.assets, "flutter_assets/fonts/MaterialIcons-Regular.otf")
        val columns = listOf(
            listOf(R.id.col0, R.id.ring0, R.id.name0, R.id.left0, R.id.pct0),
            listOf(R.id.col1, R.id.ring1, R.id.name1, R.id.left1, R.id.pct1),
            listOf(R.id.col2, R.id.ring2, R.id.name2, R.id.left2, R.id.pct2),
        )
        columns.forEachIndexed { i, (column, ring, name, left, pct) ->
            show(views, column, i < shown)
            if (i >= shown) return@forEachIndexed
            show(views, left, height >= 90)
            show(views, pct, height >= 130)
            val percent = data.getString("percent$i", "0")!!.toInt()
            val color = Color.parseColor(data.getString("color$i", "#43A047"))
            val title = data.getString("name$i", "")
            views.setTextViewText(name, title)
            views.setTextViewText(left, data.getString("left$i", ""))
            views.setTextColor(left, Color.parseColor(if (data.getString("over$i", "0") == "1") "#FF7A5C" else "#A9ABB4"))
            views.setTextViewText(pct, "$percent%")
            views.setTextColor(pct, color)
            views.setImageViewBitmap(ring, ring(percent, color, data.getString("icon$i", "0")!!.toInt(), glyphs))
            views.setContentDescription(ring, "$title $percent%")
        }
        open(context, views, R.id.root, "budgets", 5)
    }

    private fun ring(percent: Int, color: Int, icon: Int, glyphs: Typeface): Bitmap {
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
            textSize = 92f
            textAlign = Paint.Align.CENTER
            typeface = glyphs
        }
        canvas.drawText(String(Character.toChars(icon)), size / 2, size / 2 - (text.ascent() + text.descent()) / 2, text)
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
        val shown = dues.coerceAtMost(if (height < 110) 1 else if (height < 165) 2 else 3)
        val narrow = width < 180
        views.setTextViewText(R.id.title, title)
        views.setTextViewText(R.id.total, data.getString("dueTotal", "0₹"))
        show(views, R.id.header, height >= 110 || dues == 0)
        show(views, R.id.total, dues > 1 && !narrow)
        show(views, R.id.hero, shown == 1)
        val edge = if (height >= 110) 14 else 6
        pad(context, views, R.id.root, if (narrow) 8 else 14, edge, edge)

        val calendar = Calendar.getInstance()
        val utc = Calendar.getInstance(TimeZone.getTimeZone("UTC"))
        utc.clear()
        utc.set(calendar.get(Calendar.YEAR), calendar.get(Calendar.MONTH), calendar.get(Calendar.DAY_OF_MONTH))
        val today = (utc.timeInMillis / 86_400_000).toInt()

        fun daysLeft(i: Int) = data.getString("dueOn$i", "0")!!.toInt() - today
        fun countdown(days: Int) = when {
            days < 0 -> "overdue"
            days == 0 -> "today"
            days == 1 -> "1 day left"
            else -> "$days days left"
        }

        if (shown == 1) {
            val days = daysLeft(0)
            val from = data.getString("dueFrom0", "0")!!.toInt()
            val span = (data.getString("dueOn0", "0")!!.toInt() - from).coerceAtLeast(1)
            val name = data.getString("dueName0", "")
            views.setInt(R.id.heroBg, "setColorFilter", Color.parseColor(data.getString("dueColor0", "#8B5CF6")))
            views.setTextViewText(R.id.heroName, name)
            views.setTextViewText(R.id.heroAmount, data.getString("dueAmount0", ""))
            val date = data.getString("dueDate0", "")
            views.setTextViewText(R.id.heroWhen, (if (days <= 3) "⚠ " else "") + if (narrow) countdown(days) else "$date · ${countdown(days)}")
            views.setProgressBar(R.id.heroBar, 100, ((today - from) * 100 / span).coerceIn(0, 100), false)
            show(views, R.id.heroBar, height >= 100)
            show(views, R.id.heroName, height >= 90)
            val inner = if (height >= 110 && !narrow) 14 else 8
            pad(context, views, R.id.heroText, inner, 4, 4)
        }

        val rows = listOf(
            listOf(R.id.row0, R.id.dueDot0, R.id.dueName0, R.id.dueWhen0, R.id.dueAmount0),
            listOf(R.id.row1, R.id.dueDot1, R.id.dueName1, R.id.dueWhen1, R.id.dueAmount1),
            listOf(R.id.row2, R.id.dueDot2, R.id.dueName2, R.id.dueWhen2, R.id.dueAmount2),
        )
        rows.forEachIndexed { i, ids ->
            val (row, dot, name, due, amount) = ids
            val visible = shown > 1 && i < shown
            show(views, row, visible)
            if (!visible) return@forEachIndexed
            val days = daysLeft(i)
            val owed = data.getString("dueAmount$i", "")!!
            val date = data.getString("dueDate$i", "")!!
            views.setInt(dot, "setColorFilter", Color.parseColor(data.getString("dueColor$i", "#8B5CF6")))
            views.setTextViewText(name, data.getString("dueName$i", ""))
            views.setTextViewText(due, if (narrow) "$owed · ${countdown(days)}" else "$date · ${countdown(days)}")
            views.setTextColor(due, Color.parseColor(if (days <= 3) "#FF7A5C" else "#A9ABB4"))
            views.setTextViewText(amount, owed)
            show(views, amount, !narrow)
        }
        open(context, views, R.id.root, "cards", 9)
    }
}
