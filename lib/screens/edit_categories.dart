import 'package:flutter/material.dart';

import '../models.dart';
import '../widgets.dart';

const _locked = {'Other', 'Salary', 'Bills'};

class EditCategoriesScreen extends StatelessWidget {
  const EditCategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    void open(TxnKind kind, int? index) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => _CategoryForm(kind, index)));
    Widget list(TxnKind kind) {
      final items = store.categoriesOf(kind);
      return ReorderableListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: items.length,
        onReorderItem: (from, to) => store.moveCategory(kind, from, to - from),
        itemBuilder: (_, i) => ListTile(
          key: ValueKey(items[i].name),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
          leading: IconTile(items[i].icon, items[i].color, size: 36, round: true),
          title: Text(items[i].name),
          onTap: () => open(kind, i),
        ),
      );
    }

    return DefaultTabController(
      length: 2,
      initialIndex: 1,
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: const Text('Edit categories'),
            actions: [
              IconButton(
                  tooltip: 'Create new category',
                  onPressed: () => open(DefaultTabController.of(context).index == 0 ? TxnKind.income : TxnKind.expense, null),
                  icon: const Icon(Icons.add_rounded)),
            ],
            bottom: const TabBar(indicatorSize: TabBarIndicatorSize.label, tabs: [Tab(text: 'Income'), Tab(text: 'Expense')]),
          ),
          body: TabBarView(children: [list(TxnKind.income), list(TxnKind.expense)]),
        ),
      ),
    );
  }
}

class _SubForm extends StatefulWidget {
  const _SubForm(this.name, this.icon, this.color, this.taken);
  final String name;
  final int icon, color;
  final List<String> taken;
  @override
  State<_SubForm> createState() => _SubFormState();
}

class _SubFormState extends State<_SubForm> {
  final _form = GlobalKey<FormState>();
  late var _icon = widget.icon;
  late var _color = widget.color;
  late final _name = TextEditingController(text: widget.name);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    if (_form.currentState!.validate()) Navigator.pop(context, (_name.text.trim(), _icon, _color));
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SafeArea(
          child: Form(
            key: _form,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(widget.name.isEmpty ? 'New subcategory' : 'Edit subcategory', textAlign: TextAlign.center, style: const TextStyle(fontSize: 20)),
                const SizedBox(height: 16),
                NameWithIcon(
                  what: 'Subcategory',
                  controller: _name,
                  icon: _icon,
                  color: _color,
                  check: (v) => v.contains('/') || (v != widget.name && widget.taken.contains(v)) ? 'Use a different name, without "/"' : null,
                  onIcon: (i, c) => setState(() {
                    _icon = i;
                    _color = c;
                  }),
                ),
                const SizedBox(height: 16),
                FilledButton(onPressed: _save, child: const Text('Save')),
              ]),
            ),
          ),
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
  late var _kind = widget.kind;
  late var _draft = const Category('', 5, 0);
  late final Category _old = widget.index == null ? const Category('', 5, 0) : (widget.kind == TxnKind.income ? incomeCategories : expenseCategories)[widget.index!];
  late var _icon = _old.iconIndex;
  late var _color = _old.colorIndex;
  late final _name = TextEditingController(text: _old.name);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  var _gone = false;

  Category get _current => _gone ? _old : widget.index == null ? _draft : StoreScope.of(context).categoriesOf(_kind)[widget.index!];

  Future<bool> _confirm(String name) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Delete $name?'),
          content: const Text('It is in use. Its entries and budgets will move to Other.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
          ],
        ),
      ) ??
      false;

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final store = StoreScope.of(context);
    final name = _name.text.trim();
    final list = store.categoriesOf(_kind);
    final taken = list.indexWhere((c) => c.name.toLowerCase() == name.toLowerCase());
    if (name.contains('/') || (taken >= 0 && taken != widget.index)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Use a different name, without "/".')));
      return;
    }
    await store.saveCategory(_kind, widget.index, _current.copyWith(name: name, iconIndex: _icon, colorIndex: _color));
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final store = StoreScope.of(context);
    if (store.categoryUsed(_kind, _old.name) && !await _confirm(_old.name)) return;
    if (!mounted) return;
    _gone = true;
    Navigator.pop(context);
    await store.deleteCategory(_kind, widget.index!);
  }

  Future<void> _editSub([String? old]) async {
    final category = _current;
    final result = await showModalBottomSheet<(String, int, int)>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _SubForm(old ?? '', old == null ? _icon : category.subIcon(old), old == null ? _color : category.subColor(old), category.subs),
    );
    if (result == null || !mounted) return;
    final (name, icon, color) = result;
    final store = StoreScope.of(context);
    Category apply(Category c) => c.copyWith(
        subs: old == null ? [...c.subs, name] : [for (final s in c.subs) s == old ? name : s],
        styles: {...c.styles, name: [icon, color]}..removeWhere((key, _) => key == old && key != name));
    if (widget.index == null) {
      setState(() => _draft = apply(_draft));
      return;
    }
    if (old != null && old != name) await store.renameSub(_kind, widget.index!, old, name);
    final current = store.categoriesOf(_kind)[widget.index!];
    await store.saveCategory(_kind, widget.index, current.copyWith(subs: [...current.subs, if (old == null) name], styles: {...current.styles, name: [icon, color]}));
  }

  Future<void> _deleteSub(String sub) async {
    if (widget.index == null) {
      setState(() => _draft = _draft.copyWith(subs: [..._draft.subs]..remove(sub), styles: {..._draft.styles}..remove(sub)));
      return;
    }
    final store = StoreScope.of(context);
    final parent = _current.name;
    if (store.categoryUsed(_kind, parent, sub)) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Delete $sub?'),
          content: Text('It is in use. Its entries will stay under $parent with no subcategory.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    await store.deleteSub(_kind, widget.index!, sub);
  }

  @override
  Widget build(BuildContext context) {
    final locked = widget.index != null && _locked.contains(_old.name);
    final category = _current;
    return Scaffold(
      appBar: AppBar(leading: const CloseButton(), title: Text(widget.index == null ? 'New category' : 'Edit category'), actions: [
        IconButton(tooltip: 'Save', onPressed: _save, icon: const Icon(Icons.check_rounded)),
        if (widget.index != null && !locked) PopupMenuButton<void>(itemBuilder: (_) => [PopupMenuItem(onTap: _delete, child: const Text('Delete category'))]),
      ]),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(12), children: [
          if (widget.index == null) ...[
            SegmentedButton<TxnKind>(
              segments: const [ButtonSegment(value: TxnKind.income, label: Text('Income')), ButtonSegment(value: TxnKind.expense, label: Text('Expense'))],
              selected: {_kind},
              onSelectionChanged: (s) => setState(() => _kind = s.first),
            ),
            const SizedBox(height: 16),
          ],
          NameWithIcon(controller: _name, icon: _icon, color: _color, enabled: !locked, onIcon: (i, c) => setState(() {
                _icon = i;
                _color = c;
              })),
          const SizedBox(height: 8),
          Row(children: [
            const Expanded(child: Text('Subcategories', style: TextStyle(fontSize: 12))),
            IconButton(tooltip: 'Create new subcategory', onPressed: _editSub, icon: const Icon(Icons.playlist_add_rounded)),
          ]),
          const Divider(height: 1),
          for (final sub in category.subs)
            ListTile(
              contentPadding: const EdgeInsets.only(left: 8),
              leading: IconTile(category.iconFor(sub), category.colorFor(sub), size: 36, round: true),
              title: Text(sub),
              onTap: () => _editSub(sub),
              trailing: PopupMenuButton<void>(
                itemBuilder: (_) => [
                  PopupMenuItem(onTap: () => _editSub(sub), child: const Text('Edit')),
                  PopupMenuItem(onTap: () => _deleteSub(sub), child: const Text('Delete')),
                ],
              ),
            ),
        ]),
      ),
    );
  }
}
