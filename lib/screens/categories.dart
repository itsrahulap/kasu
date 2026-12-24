import 'package:flutter/material.dart';

import '../ledger.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';
import 'edit_categories.dart';

DateTime periodStart(DateTime month, bool yearly) => DateTime(month.year, yearly ? 1 : month.month);

DateTime periodEnd(DateTime month, bool yearly) => yearly ? DateTime(month.year, 12, 31) : DateTime(month.year, month.month + 1, 0);

String periodLabel(DateTime month, bool yearly) => yearly ? '${month.year}' : monthLabel(month);

class PeriodBar extends StatelessWidget {
  const PeriodBar({super.key, required this.month, required this.onChanged, this.yearly = false, this.onYearly});
  final DateTime month;
  final bool yearly;
  final ValueChanged<DateTime> onChanged;
  final ValueChanged<bool>? onYearly;

  @override
  Widget build(BuildContext context) {
    DateTime shift(int by) => yearly ? DateTime(month.year + by, month.month) : DateTime(month.year, month.month + by);
    final canGoNext = !periodStart(shift(1), yearly).isAfter(DateTime.now());
    return Row(children: [
      const SizedBox(width: 4),
      const Icon(Icons.calendar_today_outlined, size: 20),
      const SizedBox(width: 12),
      Expanded(child: Text(periodLabel(month, yearly), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600))),
      IconButton(tooltip: 'Previous', onPressed: () => onChanged(shift(-1)), icon: const Icon(Icons.chevron_left)),
      IconButton(tooltip: 'Next', onPressed: canGoNext ? () => onChanged(shift(1)) : null, icon: const Icon(Icons.chevron_right)),
      if (onYearly != null)
        PopupMenuButton<bool>(
          tooltip: 'Period length',
          icon: const Icon(Icons.filter_list),
          initialValue: yearly,
          onSelected: onYearly,
          itemBuilder: (_) => const [PopupMenuItem(value: false, child: Text('Month')), PopupMenuItem(value: true, child: Text('Year'))],
        ),
    ]);
  }
}

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});
  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  var _month = DateTime.now();
  var _yearly = false;
  var _kind = TxnKind.expense;

  @override
  Widget build(BuildContext context) {
    final txns = between(StoreScope.of(context).txns, periodStart(_month, _yearly), periodEnd(_month, _yearly));
    final totals = byCategory(txns, _kind);
    final total = totals.values.fold(0, (s, v) => s + v);
    final color = _kind == TxnKind.expense ? expenseColor : incomeColor;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    Category category(String name) => _kind == TxnKind.expense ? categoryOf(name) : incomeCategories.firstWhere((c) => c.name == name, orElse: () => incomeCategories.firstWhere((c) => c.name == 'Other'));

    return ListView(padding: const EdgeInsets.fromLTRB(12, 0, 12, 88), children: [
      ScreenTitle('Categories',
          action: IconButton(tooltip: 'Edit categories', onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const EditCategoriesScreen())), icon: const Icon(Icons.edit))),
      SegmentedButton<TxnKind>(
        segments: const [ButtonSegment(value: TxnKind.expense, label: Text('Expense')), ButtonSegment(value: TxnKind.income, label: Text('Income'))],
        selected: {_kind},
        onSelectionChanged: (s) => setState(() => _kind = s.first),
      ),
      const SizedBox(height: 8),
      PeriodBar(month: _month, yearly: _yearly, onChanged: (m) => setState(() => _month = m), onYearly: (y) => setState(() => _yearly = y)),
      const SizedBox(height: 8),
      SectionCard(children: [
        Center(
          child: Donut(
            size: 190,
            stroke: 21,
            parts: [for (final e in totals.entries) (e.value, category(e.key).color)],
            center: Padding(padding: const EdgeInsets.all(28), child: FittedBox(child: Text(money(total), style: TextStyle(fontSize: 22, color: color)))),
          ),
        ),
        const SizedBox(height: 16),
        if (totals.isEmpty) Center(child: Text('Nothing in this period', style: TextStyle(color: muted))),
        for (final e in totals.entries)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: MergeSemantics(
              child: Row(children: [
                IconTile(category(e.key).icon, category(e.key).color, size: 42, round: true),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(e.key, style: TextStyle(fontSize: 15, color: muted)),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(value: total == 0 ? 0 : e.value / total, color: category(e.key).color, minHeight: 5, borderRadius: BorderRadius.circular(3)),
                  ]),
                ),
                const SizedBox(width: 16),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(money(e.value), style: TextStyle(fontSize: 15, color: color)),
                  Text('${total == 0 ? 0 : (e.value * 100 / total).round()}%', style: TextStyle(fontSize: 12, color: muted)),
                ]),
              ]),
            ),
          ),
      ]),
    ]);
  }
}
