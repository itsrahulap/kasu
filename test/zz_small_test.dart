import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kasu/main.dart';
import 'package:kasu/models.dart';
import 'package:kasu/store.dart';
import 'package:kasu/kosh.dart';

void main() {
  testWidgets('small screen', (tester) async {
    debugPrint('at 344');
    await tester.runAsync(() async {
    for (final (family, file) in [('Roboto', 'Roboto-Regular.ttf'), ('MaterialIcons', 'MaterialIcons-Regular.otf')]) {
      final bytes = File('/opt/homebrew/share/flutter/bin/cache/artifacts/material_fonts/$file').readAsBytesSync();
      await (FontLoader(family)..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
    });
    debugPrint('at 749');
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = Size(double.parse(const String.fromEnvironment('W', defaultValue: '320')), 568);
    final problems = <String>{};
    var where = 'home';
    FlutterError.onError = (d) => problems.add('$where: ${d.exceptionAsString().split('\n').first} ${RegExp(r'lib/[^ ]+:\d+').firstMatch(d.toString())?.group(0)}');
    final store = Store();
    await store.seedBudgets();
    for (final (id, name, type) in [('a', 'Salary Account', AccountType.bank), ('b', 'Credit card', AccountType.card), ('c', 'Bank account', AccountType.bank)]) {
      await store.saveAccount(Account(id: id, name: name, type: type, opening: 123456789, limit: 100000000, last4: '1234'));
    }
    final now = DateTime.now();
    for (var i = 0; i < 40; i++) {
      await store.saveTxn(Txn(kind: i % 7 == 0 ? TxnKind.income : TxnKind.expense, amount: 9876543, date: now.subtract(Duration(days: i)), accountId: 'a', category: 'Food & Drinks', sub: 'Restaurant', note: 'A fairly long note about this'));
    }
    debugPrint('at 1814');
    final handler = FlutterError.onError;
    await tester.pumpWidget(KasuApp(store: store));
    debugPrint('at 1935');
    Future<void> settle() async {
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
    }
    Future<void> tap(Finder f, String name) async {
      where = name;
      if (f.evaluate().isEmpty) {
        problems.add('$name: not found');
        return;
      }
      await tester.tap(f.first, warnIfMissed: false);
      await settle();
    }
    Future<void> back() async {
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await settle();
    }
    debugPrint('at 2508');
    await settle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -600));
    await settle();
    await tap(find.byTooltip('Budgets'), 'budgets');
    await tap(find.text('Total').last, 'budget detail');
    await back();
    await tap(find.byTooltip('New budget'), 'budget form');
    await back();
    await back();
    await tester.drag(find.byType(ListView).first, const Offset(0, 900));
    await settle();
    await tap(find.byTooltip('Filter'), 'balance filter');
    await back();
    await tap(find.byTooltip('Settings'), 'settings');
    await tap(find.text('Accounts'), 'accounts');
    await tap(find.text('Salary Account'), 'account sheet');
    await back();
    await tap(find.byTooltip('New account'), 'account form');
    await back();
    await back();
    await back();
    for (var i = 1; i < 4; i++) {
      where = 'tab $i';
      shellTab.value = i;
      await settle();
    }
    await tap(find.byTooltip('Filters'), 'tx filters');
    await back();
    await tap(find.byTooltip('View mode'), 'calendar');
    await tap(find.byTooltip('Add transaction'), 'add sheet');
    await back();
    FlutterError.onError = FlutterError.presentError;
    expect(handler, isNotNull);
    print(problems.join('\n'));
  });
}
