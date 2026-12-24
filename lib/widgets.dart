import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'models.dart';
import 'period.dart';
import 'store.dart';
import 'theme.dart';

export 'period.dart';

class StoreScope extends InheritedNotifier<Store> {
  const StoreScope({super.key, required Store store, required super.child}) : super(notifier: store);
  static Store of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;
}

const weekdayNames = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

String shortDate(DateTime d) => '${d.day} ${monthNames[d.month - 1].substring(0, 3)}';
String monthLabel(DateTime d) => '${monthNames[d.month - 1]} ${d.year}';
String clock(DateTime d) => '${d.hour % 12 == 0 ? 12 : d.hour % 12}:${d.minute.toString().padLeft(2, '0')} ${d.hour < 12 ? 'AM' : 'PM'}';

String money(int paise, {bool sign = false}) {
  final abs = paise.abs();
  final whole = '${abs ~/ 100}'.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ' ');
  final fraction = abs % 100 == 0 ? '' : '.${(abs % 100).toString().padLeft(2, '0')}';
  return '${paise < 0 ? '-' : (sign && paise > 0 ? '+' : '')}$whole$fraction₹';
}

int? parseMoney(String text) {
  final value = double.tryParse(text.replaceAll(RegExp(r'[,\s]'), '').trim());
  return value == null || value < 0 || !value.isFinite ? null : (value * 100).round();
}

String axisLabel(double paise) {
  final r = paise / 100, a = r.abs();
  var body = '${a.toInt()}';
  if (a >= 10000) {
    final tenths = a ~/ 100;
    body = '${tenths % 10 == 0 ? tenths ~/ 10 : tenths / 10}k';
  }
  return '${r < 0 ? '-' : ''}$body₹';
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

class CardsArt extends StatelessWidget {
  const CardsArt({super.key});
  @override
  Widget build(BuildContext context) {
    Widget card(List<Color> colors, double turn, Offset at, [Widget? child]) => Transform.translate(
          offset: at,
          child: Transform.rotate(
            angle: turn,
            child: Container(
              width: 116,
              height: 76,
              padding: const EdgeInsets.all(12),
              alignment: Alignment.centerLeft,
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors)),
              child: child,
            ),
          ),
        );
    return ExcludeSemantics(
      child: SizedBox(
        height: 132,
        child: Stack(alignment: Alignment.center, children: [
          card(const [Color(0xFF5B7CFF), Color(0xFF8B3DFF)], -0.14, const Offset(-20, -18)),
          card(const [Color(0xFF3DF5B0), Color(0xFF22C7E8)], 0.08, const Offset(18, 14),
              Container(width: 22, height: 16, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(4)))),
        ]),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.title, required this.text, this.actions = const []});
  final String title, text;
  final List<Widget> actions;
  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const CardsArt(),
            const SizedBox(height: 24),
            Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text(text, textAlign: TextAlign.center, style: TextStyle(fontSize: 14, height: 1.4, color: Theme.of(context).colorScheme.onSurfaceVariant)),
            if (actions.isNotEmpty) const SizedBox(height: 28),
            for (final action in actions) Padding(padding: const EdgeInsets.only(bottom: 8), child: action),
          ]),
        ),
      );
}

class AppChip extends StatelessWidget {
  const AppChip(this.label, {super.key, this.leading, required this.color, required this.selected, required this.onTap, this.note, this.removable = false, this.solid = false});
  final String label;
  final String? note;
  final Widget? leading;
  final Color color;
  final bool selected, removable, solid;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(12);
    final ink = selected || solid ? Colors.white : scheme.onSurface;
    return Semantics(
      selected: selected,
      button: true,
      hint: removable ? 'Remove filter' : null,
      child: Material(
        color: selected || solid ? color : scheme.secondaryContainer,
        shape: RoundedRectangleBorder(borderRadius: radius, side: solid && selected ? BorderSide(color: scheme.onSurface, width: 2) : BorderSide.none),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Container(
            height: scaled(context, note == null ? 32 : 42),
            padding: EdgeInsets.only(left: leading == null || solid ? 12 : 4, right: removable ? 6 : 12),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (leading != null) ...[leading!, const SizedBox(width: 8)],
              Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, style: TextStyle(fontSize: 14, height: 1.3, letterSpacing: 0, color: ink)),
                if (note != null) Text(note!, style: TextStyle(fontSize: 12, height: 1.3, letterSpacing: 0, color: selected ? Colors.white70 : scheme.onSurfaceVariant)),
              ]),
              if (removable) ...[const SizedBox(width: 6), Icon(Icons.close_rounded, size: 16, color: ink)],
            ]),
          ),
        ),
      ),
    );
  }
}

double scaled(BuildContext context, double height) => height * math.max(1, MediaQuery.textScalerOf(context).scale(14) / 14);

Future<bool> trySave(BuildContext context, Future<void> Function() save) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await save();
    return true;
  } catch (_) {
    messenger.showSnackBar(const SnackBar(content: Text('Could not save. Try again.')));
    return false;
  }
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
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (title != null)
                Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(title!, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                      if (subtitle != null) Text(subtitle!, style: TextStyle(fontSize: 14, color: Theme.of(context).colorScheme.onSurfaceVariant)),
                    ]),
                  ),
                  trailing ?? (onTap != null ? const Icon(Icons.chevron_right_rounded) : const SizedBox.shrink()),
                ]),
              if (title != null && children.isNotEmpty) const SizedBox(height: 8),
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

class Grow extends StatelessWidget {
  const Grow(this.builder, {super.key});
  final Widget Function(double t) builder;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (_, t, _) => builder(t),
      );
}

class CashFlowCard extends StatelessWidget {
  const CashFlowCard({super.key, required this.subtitle, required this.income, required this.expense, this.trailing, this.onTap});
  final String subtitle;
  final int income, expense;
  final Widget? trailing;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    Widget line(IconData? icon, Color color, String label, int value, Color valueColor) => SizedBox(
          height: 28,
          child: Row(children: [
            SizedBox(width: 24, child: icon == null ? null : Align(alignment: Alignment.centerLeft, child: CircleAvatar(radius: 10, backgroundColor: color, child: Icon(icon, size: 14, color: Colors.white)))),
            Expanded(child: Text(label, style: const TextStyle(fontSize: 14))),
            Grow((t) => Text(money((value * t).round()), style: TextStyle(fontSize: 14, color: valueColor))),
          ]),
        );
    final total = income - expense;
    return SectionCard(title: 'Cash flow', subtitle: subtitle, trailing: trailing, onTap: onTap, children: [
      line(Icons.arrow_upward_rounded, incomeColor(context), 'Income', income, incomeColor(context)),
      line(Icons.arrow_downward_rounded, expenseColor(context), 'Expenses', expense, expenseColor(context)),
      const Divider(height: 9),
      line(null, Colors.transparent, 'Total:', total, total < 0 ? expenseColor(context) : incomeColor(context)),
    ]);
  }
}

class Donut extends StatelessWidget {
  const Donut({super.key, required this.parts, required this.center, this.size = 99, this.stroke = 6});
  final List<(int, Color)> parts;
  final Widget center;
  final double size, stroke;
  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: Grow((t) => CustomPaint(painter: _DonutPainter(parts, stroke, Theme.of(context).colorScheme.outlineVariant, t), child: Center(child: center))),
      );
}

class _DonutPainter extends CustomPainter {
  _DonutPainter(this.parts, this.stroke, this.empty, this.grow);
  final double grow;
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
    var start = math.pi;
    for (final (value, color) in parts) {
      final sweep = value / total * math.pi * 2 * grow;
      canvas.drawArc(rect, start, parts.length > 1 ? math.max(0.01, sweep - 0.035) : sweep, false, paint..color = color);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) => !listEquals(old.parts, parts) || old.empty != empty || old.grow != grow;
}

class TrendChart extends StatefulWidget {
  const TrendChart({super.key, required this.series, required this.labels, this.height = 160, this.negative, this.pointLabel, this.rows = 4, this.limit});
  final List<(List<int>, Color)> series;
  final List<String> labels;
  final double height;
  final Color? negative;
  final String Function(int index)? pointLabel;
  final int rows;
  final int? limit;
  @override
  State<TrendChart> createState() => _TrendChartState();
}

class _TrendChartState extends State<TrendChart> {
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final count = widget.series.isEmpty ? 0 : widget.series.first.$1.length;
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(builder: (context, box) {
      void pick(Offset at) {
        if (widget.pointLabel == null || count < 2) return;
        setState(() => _selected = ((at.dx - 52) / (box.maxWidth - 64) * (count - 1)).round().clamp(0, count - 1));
      }

      void clear() => setState(() => _selected = null);
      return GestureDetector(
        onTapDown: (d) => pick(d.localPosition),
        onTapUp: (_) => clear(),
        onTapCancel: clear,
        onHorizontalDragUpdate: (d) => pick(d.localPosition),
        onHorizontalDragEnd: (_) => clear(),
        child: RepaintBoundary(
          child: Grow((t) => CustomPaint(
                size: Size(box.maxWidth, widget.height),
                painter: _TrendPainter(widget, _selected != null && _selected! < count ? _selected : null, scheme.onSurface, scheme.secondaryContainer, t),
              )),
        ),
      );
    });
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter(this.chart, this.selected, this.text, this.bubble, this.grow);
  final double grow;
  final TrendChart chart;
  final int? selected;
  final Color text, bubble;

  TextPainter _layout(String s) => TextPainter(text: TextSpan(text: s, style: TextStyle(fontSize: 12, color: text)), textDirection: TextDirection.ltr)..layout();

  Path _curve(List<Offset> p) {
    final path = Path()..moveTo(p.first.dx, p.first.dy);
    final n = p.length;
    final d = [for (var i = 0; i < n - 1; i++) (p[i + 1].dy - p[i].dy) / math.max(0.001, p[i + 1].dx - p[i].dx)];
    final m = [for (var i = 0; i < n; i++) i == 0 ? d.first : (i == n - 1 ? d.last : (d[i - 1] * d[i] <= 0 ? 0.0 : (d[i - 1] + d[i]) / 2))];
    for (var i = 0; i < n - 1; i++) {
      if (d[i] == 0) {
        m[i] = 0;
        m[i + 1] = 0;
        continue;
      }
      final a = m[i] / d[i], b = m[i + 1] / d[i], h = a * a + b * b;
      if (h > 9) {
        final t = 3 / math.sqrt(h);
        m[i] = t * a * d[i];
        m[i + 1] = t * b * d[i];
      }
    }
    for (var i = 0; i < n - 1; i++) {
      final dx = (p[i + 1].dx - p[i].dx) / 3;
      path.cubicTo(p[i].dx + dx, p[i].dy + m[i] * dx, p[i + 1].dx - dx, p[i + 1].dy - m[i + 1] * dx, p[i + 1].dx, p[i + 1].dy);
    }
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    var min = 0.0, max = (chart.limit ?? 0).toDouble(), first = true;
    var longest = 0;
    for (final (values, _) in chart.series) {
      longest = math.max(longest, values.length);
    }
    for (final (values, _) in chart.series) {
      for (final v in values) {
        if (first || v < min) min = v.toDouble();
        if (v > max) max = v.toDouble();
        first = false;
      }
    }
    if (first) return;
    final top = math.max(math.max(min.abs(), max.abs()), 100.0);
    final unit = math.max(100.0, math.pow(10, (math.log(top) / math.ln10).floor() - 1).toDouble());
    var low = (min / unit).floorToDouble() * unit, high = (max / unit).ceilToDouble() * unit;
    if (high == low) {
      low -= unit;
      high += unit;
    }
    const left = 52.0, right = 12.0, head = 8.0, foot = 23.0;
    final w = size.width - left - right, bottom = size.height - foot;
    double y(num v) => bottom - (v - low) / (high - low) * (bottom - head);
    final steps = chart.rows - 1;
    for (var i = 0; i <= steps; i++) {
      final v = low + (high - low) * (steps - i) / steps;
      final t = _layout(axisLabel(v));
      t.paint(canvas, Offset(left - 8 - t.width, head + (bottom - head) * i / steps - t.height / 2));
    }
    for (var i = 0; i < chart.labels.length; i++) {
      final f = chart.labels.length == 1 ? 0.0 : i / (chart.labels.length - 1);
      final t = _layout(chart.labels[i]);
      t.paint(canvas, Offset((left + w * f - t.width / 2).clamp(0.0, size.width - t.width), size.height - t.height));
    }
    final zero = y(0).clamp(head, bottom).toDouble();
    double x(int i) => longest < 2 ? left : left + w * i / (longest - 1);
    final limit = chart.limit;
    if (limit != null) {
      final dash = Paint()
        ..color = text.withValues(alpha: 0.5)
        ..strokeWidth = 1;
      for (var from = left; from < left + w; from += 9) {
        canvas.drawLine(Offset(from, y(limit)), Offset(math.min(from + 5, left + w), y(limit)), dash);
      }
    }
    for (final (values, color) in chart.series) {
      if (values.isEmpty) continue;
      if (values.length == 1 && longest > 1) {
        canvas.drawCircle(Offset(x(0), y(values.first * grow)), 3, Paint()..color = color);
        continue;
      }
      final points = longest == 1 ? [Offset(left, y(values.first * grow)), Offset(left + w, y(values.first * grow))] : [for (var i = 0; i < values.length; i++) Offset(x(i), y(values[i] * grow))];
      final line = _curve(points);
      final area = Path.from(line)
        ..lineTo(points.last.dx, zero)
        ..lineTo(points.first.dx, zero)
        ..close();
      void draw(Color c, double from, double to, bool down) {
        canvas.drawPath(
            area,
            Paint()
              ..shader = LinearGradient(begin: down ? Alignment.topCenter : Alignment.bottomCenter, end: down ? Alignment.bottomCenter : Alignment.topCenter, colors: [c.withValues(alpha: 0.3), c.withValues(alpha: 0)])
                  .createShader(Rect.fromLTRB(left, from, size.width, math.max(to, from + 1))));
        canvas.drawPath(
            line,
            Paint()
              ..color = c
              ..style = PaintingStyle.stroke
              ..strokeCap = StrokeCap.round
              ..strokeWidth = 2);
      }

      final negative = chart.negative;
      if (negative != null && zero > head && zero < bottom) {
        canvas.save();
        canvas.clipRect(Rect.fromLTRB(0, 0, size.width, zero));
        draw(color, head, zero, true);
        canvas.restore();
        canvas.save();
        canvas.clipRect(Rect.fromLTRB(0, zero, size.width, size.height));
        draw(negative, zero, bottom, false);
        canvas.restore();
      } else {
        draw(negative != null && zero <= head ? negative : color, head, bottom, true);
      }
    }
    final sel = selected;
    if (sel == null || chart.pointLabel == null) return;
    final (values, color) = chart.series.first;
    final at = Offset(x(sel), y(values[sel]));
    canvas.drawLine(Offset(at.dx, head), Offset(at.dx, bottom), Paint()..color = text.withValues(alpha: 0.5));
    canvas.drawCircle(at, 4, Paint()..color = color);
    final t = _layout(chart.pointLabel!(sel));
    final bx = (at.dx - t.width / 2 - 6).clamp(0.0, size.width - t.width - 12);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(bx, 0, t.width + 12, t.height + 6), const Radius.circular(8)), Paint()..color = bubble);
    t.paint(canvas, Offset(bx + 6, 3));
  }

  @override
  bool shouldRepaint(_TrendPainter old) => true;
}

class NameWithIcon extends StatelessWidget {
  const NameWithIcon({super.key, required this.controller, required this.icon, required this.color, required this.onIcon, this.enabled = true, this.check, this.what = 'Category'});
  final String? Function(String)? check;
  final String what;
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
            validator: (v) => (v ?? '').trim().isEmpty ? 'Enter a name' : check?.call(v!.trim()),
          ),
        ),
        const SizedBox(width: 12),
        Semantics(
          button: true,
          label: 'Change icon and colour',
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () async {
              final picked = await showModalBottomSheet<(int, int)>(context: context, isScrollControlled: true, useSafeArea: true, builder: (_) => _IconPicker(what, icon, color));
              if (picked != null) onIcon(picked.$1, picked.$2);
            },
            child: _DropTile(appIcons[icon], appColors[color], size: 56),
          ),
        ),
      ]);
}

class _DropTile extends StatelessWidget {
  const _DropTile(this.icon, this.color, {required this.size});
  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final big = Radius.circular(size * 0.38);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.only(topLeft: big, topRight: big, bottomLeft: big, bottomRight: Radius.circular(size * 0.1))),
      child: Icon(icon, color: Colors.white, size: size * 0.55),
    );
  }
}

class _IconPicker extends StatefulWidget {
  const _IconPicker(this.what, this.icon, this.color);
  final String what;
  final int icon, color;
  @override
  State<_IconPicker> createState() => _IconPickerState();
}

class _IconPickerState extends State<_IconPicker> {
  late var _icon = widget.icon;
  late var _color = widget.color;
  final _colors = ScrollController();

  @override
  void initState() {
    super.initState();
    final column = pickerColors.indexOf(appColors[_color]) ~/ 3;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (column > 0 && _colors.hasClients) _colors.jumpTo((column * 48.0 - 96).clamp(0.0, _colors.position.maxScrollExtent));
    });
  }

  @override
  void dispose() {
    _colors.dispose();
    super.dispose();
  }

  Widget _swatch(Color color) {
    final selected = color == appColors[_color];
    return IconButton(
      tooltip: 'Colour ${pickerColors.indexOf(color) + 1}',
      isSelected: selected,
      padding: EdgeInsets.zero,
      onPressed: () => setState(() => _color = appColors.indexOf(color)),
      icon: CircleAvatar(radius: selected ? 21 : 18, backgroundColor: color, child: selected ? const Icon(Icons.check_rounded, size: 20, color: Colors.white) : null),
    );
  }

  Widget _choice(IconData data) {
    final index = appIcons.indexOf(data);
    return IconButton(
      tooltip: 'Icon ${index + 1}',
      isSelected: index == _icon,
      style: IconButton.styleFrom(backgroundColor: index == _icon ? Theme.of(context).colorScheme.surfaceContainerHighest : null),
      onPressed: () => setState(() => _icon = index),
      icon: Icon(data, color: Theme.of(context).colorScheme.onSurface),
    );
  }

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final head = Column(mainAxisSize: MainAxisSize.min, children: [
      const SizedBox(height: 12),
      _DropTile(appIcons[_icon], appColors[_color], size: 64),
      const SizedBox(height: 12),
      SizedBox(
        height: 144,
        child: GridView.count(
          controller: _colors,
          crossAxisCount: 3,
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          children: [for (final c in pickerColors) _swatch(c)],
        ),
      ),
    ]);
    return LayoutBuilder(builder: (context, box) {
      final pinned = box.maxHeight >= 500;
      return Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
          child: Row(children: [
            IconButton(tooltip: 'Close', onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded)),
            Expanded(child: Text('${widget.what} icon', textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 20))),
            const SizedBox(width: 48),
          ]),
        ),
        if (pinned) head,
        Expanded(
          child: CustomScrollView(slivers: [
            if (!pinned) SliverToBoxAdapter(child: head),
            for (final (name, icons) in iconGroups) ...[
              SliverToBoxAdapter(
                child: Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 4), child: Text(name, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: muted))),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                sliver: SliverGrid.extent(maxCrossAxisExtent: 48, children: [for (final i in icons) _choice(i)]),
              ),
            ],
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
          child: SizedBox(width: double.infinity, child: FilledButton(onPressed: () => Navigator.pop(context, (_icon, _color)), child: const Text('Save'))),
        ),
      ]);
    });
  }
}
