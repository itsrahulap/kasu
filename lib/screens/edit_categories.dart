import 'package:flutter/material.dart';

import '../models.dart';
import '../widgets.dart';

const _locked = {'Other', 'Salary', 'Bills'};

class EditCategoriesScreen extends StatefulWidget {
  const EditCategoriesScreen({super.key});
  @override
  State<EditCategoriesScreen> createState() => _EditCategoriesScreenState();
}

class _EditCategoriesScreenState extends State<EditCategoriesScreen> {
  var _kind = TxnKind.expense;

  void _open(int? index) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => _CategoryForm(_kind, index)));

  void _openSub(int index, [String? old]) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => _SubForm(_kind, index, old)));

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final list = store.categoriesOf(_kind);
    Widget arrows(int i) => Row(mainAxisSize: MainAxisSize.min, children: [
          IconButton(tooltip: 'Move up', onPressed: i == 0 ? null : () => store.moveCategory(_kind, i, -1), icon: const Icon(Icons.keyboard_arrow_up)),
          IconButton(tooltip: 'Move down', onPressed: i == list.length - 1 ? null : () => store.moveCategory(_kind, i, 1), icon: const Icon(Icons.keyboard_arrow_down)),
        ]);
    return Scaffold(
      appBar: AppBar(title: const Text('Edit categories'), actions: [IconButton(tooltip: 'Create new category', onPressed: () => _open(null), icon: const Icon(Icons.add))]),
      body: ListView(padding: const EdgeInsets.all(12), children: [
        SegmentedButton<TxnKind>(
          segments: const [ButtonSegment(value: TxnKind.expense, label: Text('Expense')), ButtonSegment(value: TxnKind.income, label: Text('Income'))],
          selected: {_kind},
          onSelectionChanged: (s) => setState(() => _kind = s.first),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < list.length; i++)
          Card(
            clipBehavior: Clip.antiAlias,
            margin: const EdgeInsets.only(bottom: 12),
            child: Column(children: [
              ListTile(leading: IconTile(list[i].icon, list[i].color, size: 42, round: true), title: Text(list[i].name), trailing: arrows(i), onTap: () => _open(i)),
              for (final s in list[i].subs)
                ListTile(
                  contentPadding: const EdgeInsets.only(left: 56, right: 16),
                  leading: IconTile(list[i].iconFor(s), list[i].colorFor(s), size: 28, round: true),
                  title: Text(s),
                  onTap: () => _openSub(i, s),
                ),
              ListTile(
                contentPadding: const EdgeInsets.only(left: 58, right: 16),
                leading: Icon(Icons.add, color: Theme.of(context).colorScheme.primary),
                title: Text('Add subcategory', style: TextStyle(color: Theme.of(context).colorScheme.primary)),
                onTap: () => _openSub(i),
              ),
            ]),
          ),
      ]),
    );
  }
}

class _SubForm extends StatefulWidget {
  const _SubForm(this.kind, this.index, this.old);
  final TxnKind kind;
  final int index;
  final String? old;
  @override
  State<_SubForm> createState() => _SubFormState();
}

class _SubFormState extends State<_SubForm> {
  final _form = GlobalKey<FormState>();
  late final Category _category = (widget.kind == TxnKind.income ? incomeCategories : expenseCategories)[widget.index];
  late var _icon = _category.subIcon(widget.old ?? '');
  late var _color = _category.subColor(widget.old ?? '');
  late final _name = TextEditingController(text: widget.old);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final store = StoreScope.of(context);
    final name = _name.text.trim();
    final old = widget.old;
    if (name.contains('/') || (name != old && _category.subs.contains(name))) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Use a different name, without "/".')));
      return;
    }
    Navigator.pop(context);
    if (old != null && name != old) await store.renameSub(widget.kind, widget.index, old, name);
    final current = store.categoriesOf(widget.kind)[widget.index];
    await store.saveCategory(widget.kind, widget.index,
        current.copyWith(subs: [...current.subs, if (old == null) name], styles: {...current.styles, name: [_icon, _color]}));
  }

  Future<void> _delete() async {
    final store = StoreScope.of(context);
    if (store.categoryUsed(widget.kind, _category.name, widget.old)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('This subcategory is in use and cannot be deleted.')));
      return;
    }
    Navigator.pop(context);
    await store.saveCategory(widget.kind, widget.index,
        _category.copyWith(subs: [..._category.subs]..remove(widget.old), styles: {..._category.styles}..remove(widget.old)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.old == null ? 'New subcategory' : 'Edit subcategory'), actions: [
          IconButton(tooltip: 'Save', onPressed: _save, icon: const Icon(Icons.check)),
          if (widget.old != null) IconButton(tooltip: 'Delete subcategory', onPressed: _delete, icon: const Icon(Icons.delete_outline)),
        ]),
        body: Form(
          key: _form,
          child: ListView(padding: const EdgeInsets.all(16), children: [
            NameWithIcon(controller: _name, icon: _icon, color: _color, onIcon: (i, c) => setState(() {
                  _icon = i;
                  _color = c;
                })),
          ]),
        ),
      );
}

class _CategoryForm extends StatefulWidget {
  const _CategoryForm(this.kind, this.index);
  final TxnKind kind;
  final int? index;
  @override
  State<_CategoryForm> createState() => _CategoryFormState();
}

class _CategoryFormState extends State<_CategoryForm> {
  final _form = GlobalKey<FormState>();
  late final Category _old = widget.index == null ? const Category('', 5, 0) : (widget.kind == TxnKind.income ? incomeCategories : expenseCategories)[widget.index!];
  late var _icon = _old.iconIndex;
  late var _color = _old.colorIndex;
  late final _name = TextEditingController(text: _old.name);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final store = StoreScope.of(context);
    final name = _name.text.trim();
    final list = store.categoriesOf(widget.kind);
    final taken = list.indexWhere((c) => c.name.toLowerCase() == name.toLowerCase());
    if (name.contains('/') || (taken >= 0 && taken != widget.index)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Use a different name, without "/".')));
      return;
    }
    await store.saveCategory(widget.kind, widget.index, _old.copyWith(name: name, iconIndex: _icon, colorIndex: _color));
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final store = StoreScope.of(context);
    if (store.categoryUsed(widget.kind, _old.name)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('This category is in use and cannot be deleted.')));
      return;
    }
    Navigator.pop(context);
    await store.deleteCategory(widget.kind, widget.index!);
  }

  @override
  Widget build(BuildContext context) {
    final locked = widget.index != null && _locked.contains(_old.name);
    return Scaffold(
      appBar: AppBar(title: Text(widget.index == null ? 'New category' : 'Edit category'), actions: [
        IconButton(tooltip: 'Save', onPressed: _save, icon: const Icon(Icons.check)),
        if (widget.index != null && !locked) IconButton(tooltip: 'Delete category', onPressed: _delete, icon: const Icon(Icons.delete_outline)),
      ]),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          NameWithIcon(controller: _name, icon: _icon, color: _color, enabled: !locked, onIcon: (i, c) => setState(() {
                _icon = i;
                _color = c;
              })),
        ]),
      ),
    );
  }
}
