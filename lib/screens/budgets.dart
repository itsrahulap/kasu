import 'package:flutter/material.dart';

import '../ledger.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';
import 'categories.dart';

class BudgetsScreen extends StatefulWidget {
  const BudgetsScreen({super.key});
  @override
  State<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends State<BudgetsScreen> {
  var _month = DateTime.now();

  void _edit(List<String> categories, [Budget? budget]) => showDialog<void>(context: context, builder: (_) => _BudgetDialog(StoreScope.of(context), categories, budget));

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final budgets = store.budgets;
    final spent = byCategory(inMonth(store.txns, _month));
    final free = [for (final c in expenseCategories) if (!budgets.any((b) => b.category == c.name)) c.name];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Budgets'),
        actions: [if (free.isNotEmpty) IconButton(tooltip: 'Add budget', onPressed: () => _edit(free), icon: const Icon(Icons.add))],
      ),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(12, 0, 12, 24), children: [
          PeriodBar(month: _month, onChanged: (m) => setState(() => _month = m)),
          const SizedBox(height: 8),
          SectionCard(children: [
            if (budgets.isEmpty)
              const Padding(padding: EdgeInsets.all(8), child: Text('No budgets yet. Tap + to set a limit for a category.', textAlign: TextAlign.center))
            else ...[
              _BudgetRow('Total', Icons.track_changes, const Color(0xFF6E8781), budgets.fold(0, (s, b) => s + (spent[b.category] ?? 0)), budgets.fold(0, (s, b) => s + b.limit)),
              for (final b in budgets)
                _BudgetRow(b.category, categoryOf(b.category).icon, categoryOf(b.category).color, spent[b.category] ?? 0, b.limit, onTap: () => _edit([b.category], b)),
            ],
          ]),
        ]),
      ),
    );
  }
}

class _BudgetRow extends StatelessWidget {
  const _BudgetRow(this.name, this.icon, this.color, this.spent, this.limit, {this.onTap});
  final String name;
  final IconData icon;
  final Color color;
  final int spent, limit;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final ratio = limit == 0 ? 0.0 : spent / limit;
    final state = ratio > 1 ? expenseColor : ratio > 0.9 ? warnColor : incomeColor;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: MergeSemantics(
          child: Row(children: [
            Column(children: [
              SizedBox(
                width: 48,
                height: 48,
                child: Stack(alignment: Alignment.center, children: [
                  SizedBox.expand(child: CircularProgressIndicator(value: ratio.clamp(0, 1).toDouble(), strokeWidth: 3.5, color: state)),
                  IconTile(icon, color, size: 34, round: true),
                ]),
              ),
              const SizedBox(height: 4),
              Text('${(ratio * 100).round()}%', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: muted)),
            ]),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(name, style: const TextStyle(fontSize: 15)),
                Text('${money(spent)} of ${money(limit)}', style: TextStyle(fontSize: 12, color: muted)),
              ]),
            ),
            Text(money(limit - spent), style: TextStyle(fontSize: 15, color: spent > limit ? expenseColor : incomeColor)),
          ]),
        ),
      ),
    );
  }
}

class _BudgetDialog extends StatefulWidget {
  const _BudgetDialog(this.store, this.categories, this.budget);
  final Store store;
  final List<String> categories;
  final Budget? budget;
  @override
  State<_BudgetDialog> createState() => _BudgetDialogState();
}

class _BudgetDialogState extends State<_BudgetDialog> {
  late var _category = widget.categories.first;
  late final _limit = TextEditingController(text: widget.budget == null ? '' : '${widget.budget!.limit / 100}'.replaceFirst(RegExp(r'\.0$'), ''));
  String? _error;

  @override
  void dispose() {
    _limit.dispose();
    super.dispose();
  }

  void _save() {
    final limit = parseMoney(_limit.text);
    if (limit == null || limit == 0) return setState(() => _error = 'Enter an amount above zero');
    widget.store.saveBudget(Budget(category: _category, limit: limit));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.budget == null ? 'New budget' : _category),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          if (widget.budget == null)
            DropdownButtonFormField<String>(
              initialValue: _category,
              decoration: const InputDecoration(labelText: 'Category'),
              items: [for (final c in widget.categories) DropdownMenuItem(value: c, child: Text(c))],
              onChanged: (c) => _category = c!,
            ),
          TextField(
            controller: _limit,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: 'Monthly limit', prefixText: '₹', errorText: _error),
            onSubmitted: (_) => _save(),
          ),
        ]),
        actions: [
          if (widget.budget != null)
            TextButton(
              onPressed: () {
                widget.store.deleteBudget(widget.budget!.id);
                Navigator.pop(context);
              },
              child: const Text('Delete', style: TextStyle(color: expenseColor)),
            ),
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(onPressed: _save, child: const Text('Save')),
        ],
      );
}
