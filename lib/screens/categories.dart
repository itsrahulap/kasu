import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../kosh.dart';
import '../ledger.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';
import 'add_txn.dart';
import 'edit_categories.dart';

final _period = PeriodState();
var _income = false;

Category categoryNamed(TxnKind kind, String name) {
  final list = kind == TxnKind.income ? incomeCategories : expenseCategories;
  return list.firstWhere((c) => c.name == name, orElse: () => list.firstWhere((c) => c.name == 'Other', orElse: () => Category(name, 5, 5)));
}

Future<void> showCategorySheet(BuildContext context, Category category, TxnKind kind, List<Txn> txns, String period) {
  final mine = txns.where((t) => t.kind == kind && t.category == category.name).toList();
  final total = mine.fold(0, (s, t) => s + t.amount);
  final subs = <String, int>{};
  for (final t in mine.where((t) => t.sub.isNotEmpty)) {
    subs[t.sub] = (subs[t.sub] ?? 0) + t.amount;
  }
  final sorted = subs.entries.toList()..sort((a, b) => b.value - a.value);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheet) {
      final color = kind == TxnKind.income ? incomeColor(sheet) : expenseColor(sheet);
      void jump(ValueNotifier<TxFilter> filter, int tab) {
        Navigator.pop(sheet);
        filter.value = TxFilter(kinds: {kind}, categories: {category.name});
        shellTab.value = tab;
      }

      return SafeArea(
        child: SingleChildScrollView(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              IconButton(tooltip: 'Close', onPressed: () => Navigator.pop(sheet), icon: const Icon(Icons.close_rounded)),
              IconButton(
                  tooltip: 'Edit',
                  onPressed: () {
                    Navigator.pop(sheet);
                    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const EditCategoriesScreen()));
                  },
                  icon: const Icon(Icons.edit_rounded)),
            ]),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(children: [IconTile(category.icon, category.color, size: 42, round: true), const SizedBox(width: 12), Text(category.name, style: const TextStyle(fontSize: 22))]),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(children: [Expanded(child: Text(period, style: const TextStyle(fontSize: 16))), Text(money(total), style: TextStyle(fontSize: 16, color: color))]),
            ),
            const Divider(height: 1),
            if (sorted.isEmpty)
              const Padding(padding: EdgeInsets.all(28), child: Text('No subcategories', textAlign: TextAlign.center))
            else
              for (final e in sorted) ShareRow(icon: category.iconFor(e.key), color: category.colorFor(e.key), name: e.key, amount: e.value, total: total, amountColor: color),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 12, 8),
              child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                IconButton(tooltip: 'Analytics', onPressed: () => jump(analyticsFilter, 2), icon: const Icon(Icons.insert_chart_rounded)),
                IconButton(tooltip: 'Transactions', onPressed: () => jump(txFilter, 3), icon: const Icon(Icons.assignment_rounded)),
                IconButton.filledTonal(
                    tooltip: 'New transaction',
                    onPressed: () {
                      Navigator.pop(sheet);
                      showAddTxn(context, kind: kind, category: category.name);
                    },
                    icon: const Icon(Icons.add_rounded)),
              ]),
            ),
          ]),
        ),
      );
    },
  );
}

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});
  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(valueListenable: categoriesFilter, builder: (context, filter, _) => _body(context, filter));

  Widget _body(BuildContext context, TxFilter filter) {
    final all = StoreScope.of(context).txns;
    final span = _period.span(all);
    final txns = all.where((t) => span.contains(t.date) && filter.matches(t)).toList();
    final income = sumOf(txns, TxnKind.income), expense = sumOf(txns, TxnKind.expense);
    final kind = _income ? TxnKind.income : TxnKind.expense;
    final totals = byCategory(txns, kind);
    final total = _income ? income : expense;
    final color = _income ? incomeColor(context) : expenseColor(context);

    final title = TabBarTitle('Categories',
        action: IconButton(tooltip: 'Edit categories', onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const EditCategoriesScreen())), icon: const Icon(Icons.edit_rounded)));
    if (all.isEmpty) {
      return Column(children: [
        title,
        Expanded(
          child: EmptyState(title: 'No spending yet', text: 'Add an entry to see where your money goes.', actions: [
            FilledButton(onPressed: () => showAddTxn(context), child: const Text('Add entry')),
          ]),
        ),
      ]);
    }

    return Column(children: [
      title,
      PeriodHeader(state: _period, span: span, onChanged: () => setState(() {}), onFilter: () => showFilters(context, categoriesFilter)),
      FilterChipRow(categoriesFilter),
      Expanded(
        child: ListView(padding: const EdgeInsets.only(bottom: 16), children: [
          _LabeledDonut(
            slices: [for (final e in totals.entries) (e.key, categoryNamed(kind, e.key).color, e.value)],
            primary: (money(total), color),
            secondary: (money(_income ? expense : income), _income ? expenseColor(context) : incomeColor(context)),
            onCenterTap: () => setState(() => _income = !_income),
          ),
          for (final e in totals.entries)
            ShareRow(
              icon: categoryNamed(kind, e.key).icon,
              color: categoryNamed(kind, e.key).color,
              name: e.key,
              amount: e.value,
              total: total,
              amountColor: color,
              onTap: () => showCategorySheet(context, categoryNamed(kind, e.key), kind, txns, span.label),
            ),
        ]),
      ),
    ]);
  }
}

class _LabeledDonut extends StatelessWidget {
  const _LabeledDonut({required this.slices, required this.primary, required this.secondary, required this.onCenterTap});
  final List<(String, Color, int)> slices;
  final (String, Color) primary, secondary;
  final VoidCallback onCenterTap;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onCenterTap,
      child: Grow((t) => CustomPaint(size: const Size(double.infinity, 242), painter: _LabeledPainter(slices, primary, secondary, scheme.onSurface, scheme.outlineVariant, t))),
    );
  }
}

class _LabeledPainter extends CustomPainter {
  _LabeledPainter(this.slices, this.primary, this.secondary, this.text, this.track, this.grow);
  final double grow;
  final List<(String, Color, int)> slices;
  final (String, Color) primary, secondary;
  final Color text, track;

  TextPainter _layout(String s, Color color, double size) =>
      TextPainter(text: TextSpan(text: s, style: TextStyle(fontSize: size, color: color)), textDirection: TextDirection.ltr)..layout();

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    const r = 84.0;
    final rect = Rect.fromCircle(center: c, radius: r);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12;
    final total = slices.fold(0, (s, x) => s + x.$3);
    final big = _layout(primary.$1, primary.$2, 18), small = _layout(secondary.$1, secondary.$2, 17);
    big.paint(canvas, Offset(c.dx - big.width / 2, c.dy - big.height + 3));
    small.paint(canvas, Offset(c.dx - small.width / 2, c.dy + 3));
    if (total <= 0) {
      canvas.drawCircle(c, r, paint..color = track);
      return;
    }
    var start = math.pi;
    final labels = <(int, double, double, bool)>[];
    for (var i = 0; i < slices.length; i++) {
      final sweep = slices[i].$3 / total * math.pi * 2;
      canvas.drawArc(rect, math.pi + (start - math.pi) * grow + (slices.length > 1 ? 0.013 : 0), math.max(0.01, sweep * grow - (slices.length > 1 ? 0.026 : 0)), false, paint..color = slices[i].$2);
      final mid = start + sweep / 2;
      if (slices[i].$3 * 100 >= total) labels.add((i, mid, c.dy + (r + 18) * math.sin(mid), math.cos(mid) >= 0));
      start += sweep;
    }
    for (final right in [true, false]) {
      final group = labels.where((l) => l.$4 == right).toList()..sort((a, b) => a.$3.compareTo(b.$3));
      final ys = [for (final l in group) l.$3];
      for (var k = 1; k < ys.length; k++) {
        if (ys[k] - ys[k - 1] < 18) ys[k] = ys[k - 1] + 18;
      }
      final over = ys.isEmpty ? 0.0 : ys.last - (size.height - 9);
      for (var k = 0; k < group.length; k++) {
        final (i, mid, _, _) = group[k];
        final y = over > 0 ? ys[k] - over : ys[k];
        final color = slices[i].$2;
        final ring = c + Offset(math.cos(mid), math.sin(mid)) * (r + 9);
        final elbow = c.dx + (r + 20) * math.cos(mid);
        final end = elbow + (right ? 8 : -8);
        canvas.drawCircle(ring, 2, Paint()..color = color);
        canvas.drawPath(
            Path()
              ..moveTo(ring.dx, ring.dy)
              ..lineTo(elbow, y)
              ..lineTo(end, y),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5
              ..color = color);
        final t = _layout(slices[i].$1, text, 14);
        t.paint(canvas, Offset(right ? end + 4 : end - 4 - t.width, y - t.height / 2));
      }
    }
  }

  @override
  bool shouldRepaint(_LabeledPainter old) => true;
}
