import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'models.dart';
import 'store.dart';
import 'theme.dart';

class StoreScope extends InheritedNotifier<Store> {
  const StoreScope({super.key, required Store store, required super.child}) : super(notifier: store);
  static Store of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;
}

const monthNames = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
const weekdayNames = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

String shortDate(DateTime d) => '${d.day} ${monthNames[d.month - 1].substring(0, 3)}';
String monthLabel(DateTime d) => '${monthNames[d.month - 1]} ${d.year}';
String clock(DateTime d) => '${d.hour % 12 == 0 ? 12 : d.hour % 12}:${d.minute.toString().padLeft(2, '0')} ${d.hour < 12 ? 'AM' : 'PM'}';

String money(int paise) {
  final abs = paise.abs();
  final digits = '${abs ~/ 100}';
  var whole = digits;
  if (digits.length > 3) {
    final head = digits.substring(0, digits.length - 3).replaceAllMapped(RegExp(r'\B(?=(\d{2})+(?!\d))'), (_) => ',');
    whole = '$head,${digits.substring(digits.length - 3)}';
  }
  final fraction = abs % 100 == 0 ? '' : '.${(abs % 100).toString().padLeft(2, '0')}';
  return '${paise < 0 ? '−' : ''}₹$whole$fraction';
}

int? parseMoney(String text) {
  final value = double.tryParse(text.replaceAll(',', '').trim());
  return value == null || value < 0 || !value.isFinite ? null : (value * 100).round();
}

class ScreenTitle extends StatelessWidget {
  const ScreenTitle(this.title, {super.key, this.action});
  final String title;
  final Widget? action;
  @override
  Widget build(BuildContext context) => SizedBox(
        height: 64,
        child: Row(children: [
          const SizedBox(width: 4),
          Expanded(child: Text(title, style: const TextStyle(fontSize: 22))),
          ?action,
        ]),
      );
}

class SectionCard extends StatelessWidget {
  const SectionCard({super.key, this.title, this.subtitle, this.trailing, this.onTap, this.children = const []});
  final String? title, subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (title != null)
                Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(title!, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                      if (subtitle != null) Text(subtitle!, style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                    ]),
                  ),
                  trailing ?? (onTap != null ? const Icon(Icons.chevron_right) : const SizedBox.shrink()),
                ]),
              if (title != null && children.isNotEmpty) const SizedBox(height: 12),
              ...children,
            ]),
          ),
        ),
      );
}

class IconTile extends StatelessWidget {
  const IconTile(this.icon, this.color, {super.key, this.size = 36, this.round = false});
  final IconData icon;
  final Color color;
  final double size;
  final bool round;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(round ? size : size * 0.27)),
        child: Icon(icon, color: Colors.white, size: size * 0.55),
      );
}

class ItemRow extends StatelessWidget {
  const ItemRow({super.key, required this.icon, required this.color, required this.title, this.subtitle, this.amount, this.amountColor, this.extra, this.onTap});
  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle, amount, extra;
  final Color? amountColor;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(children: [
          IconTile(icon, color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
              if (subtitle != null) Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: muted)),
            ]),
          ),
          const SizedBox(width: 8),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            if (amount != null) Text(amount!, style: TextStyle(color: amountColor)),
            if (extra != null) Text(extra!, style: TextStyle(fontSize: 11, color: muted)),
          ]),
        ]),
      ),
    );
  }
}

class CashFlowCard extends StatelessWidget {
  const CashFlowCard({super.key, required this.subtitle, required this.income, required this.expense});
  final String subtitle;
  final int income, expense;
  @override
  Widget build(BuildContext context) {
    Widget line(IconData icon, Color color, String label, int value) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(children: [
            CircleAvatar(radius: 9, backgroundColor: color, child: Icon(icon, size: 13, color: Colors.white)),
            const SizedBox(width: 8),
            Expanded(child: Text(label)),
            Text(money(value), style: TextStyle(color: color)),
          ]),
        );
    return SectionCard(title: 'Cash flow', subtitle: subtitle, children: [
      line(Icons.arrow_upward, incomeColor(context), 'Income', income),
      line(Icons.arrow_downward, expenseColor(context), 'Expenses', expense),
      const Divider(),
      Row(children: [const Expanded(child: Text('Total:')), Text(money(income - expense), style: const TextStyle(fontWeight: FontWeight.w600))]),
    ]);
  }
}

class Donut extends StatelessWidget {
  const Donut({super.key, required this.parts, required this.center, this.size = 110, this.stroke = 14});
  final List<(int, Color)> parts;
  final Widget center;
  final double size, stroke;
  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _DonutPainter(parts, stroke, Theme.of(context).colorScheme.outlineVariant), child: Center(child: center)),
      );
}

class _DonutPainter extends CustomPainter {
  _DonutPainter(this.parts, this.stroke, this.empty);
  final List<(int, Color)> parts;
  final double stroke;
  final Color empty;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(stroke / 2, stroke / 2, size.width - stroke, size.height - stroke);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    final total = parts.fold(0, (s, p) => s + p.$1);
    if (total <= 0) {
      canvas.drawArc(rect, 0, math.pi * 2, false, paint..color = empty);
      return;
    }
    var start = -math.pi / 2;
    for (final (value, color) in parts) {
      final sweep = value / total * math.pi * 2;
      canvas.drawArc(rect, start, parts.length > 1 ? math.max(0, sweep - 0.03) : sweep, false, paint..color = color);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) => true;
}

class TrendChart extends StatelessWidget {
  const TrendChart({super.key, required this.series, required this.labels, this.height = 180});
  final List<(List<int>, Color)> series;
  final List<String> labels;
  final double height;
  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        child: CustomPaint(
          size: Size.infinite,
          painter: _TrendPainter(series, labels, Theme.of(context).colorScheme.outlineVariant, Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      );
}

class _TrendPainter extends CustomPainter {
  _TrendPainter(this.series, this.labels, this.grid, this.text);
  final List<(List<int>, Color)> series;
  final List<String> labels;
  final Color grid, text;

  void _write(Canvas canvas, String s, Offset at, {double align = 0}) {
    final painter = TextPainter(text: TextSpan(text: s, style: TextStyle(fontSize: 11, color: text)), textDirection: TextDirection.ltr)..layout();
    painter.paint(canvas, at - Offset(painter.width * align, painter.height / 2));
  }

  String _axis(double paise) {
    final r = paise / 100;
    if (r.abs() >= 100000) return '₹${(r / 100000).toStringAsFixed(1)}L';
    if (r.abs() >= 1000) return '₹${(r / 1000).toStringAsFixed(0)}k';
    return '₹${r.toStringAsFixed(0)}';
  }

  @override
  void paint(Canvas canvas, Size size) {
    const left = 44.0, bottom = 20.0, top = 6.0;
    final all = series.expand((s) => s.$1);
    var low = all.fold(0, math.min).toDouble();
    var high = all.fold(0, math.max).toDouble();
    if (high == low) high = low + 100000;
    final w = size.width - left, h = size.height - bottom - top;
    double y(num v) => top + h - (v - low) / (high - low) * h;
    for (var i = 0; i <= 3; i++) {
      final v = low + (high - low) * i / 3;
      canvas.drawLine(Offset(left, y(v)), Offset(size.width, y(v)), Paint()..color = grid);
      _write(canvas, _axis(v), Offset(left - 6, y(v)), align: 1);
    }
    for (var i = 0; i < labels.length; i++) {
      final f = labels.length == 1 ? 0.0 : i / (labels.length - 1);
      _write(canvas, labels[i], Offset(left + w * f, size.height - 7), align: f);
    }
    for (final (values, color) in series) {
      if (values.isEmpty) continue;
      final points = values.length == 1 ? [values.first, values.first] : values;
      double x(num i) => left + w * i / (points.length - 1);
      final path = Path()..moveTo(x(0), y(points.first));
      for (var i = 1; i < points.length; i++) {
        path.cubicTo(x(i - 0.5), y(points[i - 1]), x(i - 0.5), y(points[i]), x(i), y(points[i]));
      }
      final area = Path.from(path)
        ..lineTo(x(points.length - 1), y(low))
        ..lineTo(x(0), y(low))
        ..close();
      canvas.drawPath(area, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [color.withValues(alpha: 0.25), color.withValues(alpha: 0)]).createShader(Offset.zero & size));
      canvas.drawPath(
          path,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2);
    }
  }

  @override
  bool shouldRepaint(_TrendPainter old) => true;
}

class NameWithIcon extends StatelessWidget {
  const NameWithIcon({super.key, required this.controller, required this.icon, required this.color, required this.onIcon, this.enabled = true});
  final TextEditingController controller;
  final int icon, color;
  final bool enabled;
  final void Function(int icon, int color) onIcon;

  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: TextFormField(
            controller: controller,
            enabled: enabled,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Name', border: OutlineInputBorder()),
            validator: (v) => (v ?? '').trim().isEmpty ? 'Enter a name' : null,
          ),
        ),
        const SizedBox(width: 12),
        Semantics(
          button: true,
          label: 'Change icon and colour',
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => showModalBottomSheet<void>(context: context, showDragHandle: true, isScrollControlled: true, builder: (_) => _IconPicker(icon, color, onIcon)),
            child: IconTile(appIcons[icon], appColors[color], size: 56),
          ),
        ),
      ]);
}

class _IconPicker extends StatefulWidget {
  const _IconPicker(this.icon, this.color, this.onPick);
  final int icon, color;
  final void Function(int icon, int color) onPick;
  @override
  State<_IconPicker> createState() => _IconPickerState();
}

class _IconPickerState extends State<_IconPicker> {
  late var _icon = widget.icon;
  late var _color = widget.color;

  void _pick({int? icon, int? color}) {
    setState(() {
      _icon = icon ?? _icon;
      _color = color ?? _color;
    });
    widget.onPick(_icon, _color);
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        child: SizedBox(
          height: 420,
          child: ListView(padding: const EdgeInsets.all(16), children: [
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (var i = 0; i < appColors.length; i++)
                IconButton(
                  tooltip: 'Colour ${i + 1}',
                  onPressed: () => _pick(color: i),
                  icon: CircleAvatar(radius: 16, backgroundColor: appColors[i], child: i == _color ? const Icon(Icons.check, size: 18, color: Colors.white) : null),
                ),
            ]),
            const Divider(),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (var i = 0; i < appIcons.length; i++)
                IconButton(
                  tooltip: 'Icon ${i + 1}',
                  isSelected: i == _icon,
                  onPressed: () => _pick(icon: i),
                  icon: IconTile(appIcons[i], i == _icon ? appColors[_color] : Theme.of(context).colorScheme.outline, size: 40),
                ),
            ]),
          ]),
        ),
      );
}
