import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import 'ledger.dart';
import 'models.dart';

class Store extends ChangeNotifier {
  Store([this._db]);
  final Database? _db;
  final Map<String, Account> _accounts = {};
  final Map<String, Txn> _txns = {};
  final Map<String, Bill> _bills = {};
  final Map<String, Budget> _budgets = {};
  ThemeMode themeMode = ThemeMode.system;

  static Future<Store> open() async {
    final db = await openDatabase(join(await getDatabasesPath(), 'hisab.db'), version: 1,
        onCreate: (db, _) => db.execute('CREATE TABLE records (kind TEXT, id TEXT, json TEXT, PRIMARY KEY (kind, id))'));
    final store = Store(db);
    for (final row in await db.query('records')) {
      final j = jsonDecode(row['json'] as String) as Map<String, Object?>;
      final id = row['id'] as String;
      switch (row['kind']) {
        case 'account':
          store._accounts[id] = Account.fromJson(j);
        case 'txn':
          store._txns[id] = Txn.fromJson(j);
        case 'bill':
          store._bills[id] = Bill.fromJson(j);
        case 'budget':
          store._budgets[id] = Budget.fromJson(j);
        case 'setting':
          store.themeMode = ThemeMode.values.byName(j['theme'] as String);
      }
    }
    if (store._accounts.isEmpty) await store.saveAccount(Account(name: 'Cash', type: AccountType.cash));
    return store;
  }

  List<Account> get accounts => _accounts.values.toList();
  List<Txn> get txns => _txns.values.toList()..sort((a, b) => b.date.compareTo(a.date));
  List<Bill> get bills => _bills.values.toList()..sort((a, b) => a.due.compareTo(b.due));
  List<Budget> get budgets => _budgets.values.toList();
  Account? account(String? id) => _accounts[id];
  List<Account> accountsOf(AccountType type) => accounts.where((a) => a.type == type).toList();

  Future<void> _put(String kind, String id, Map<String, Object?> json) async {
    notifyListeners();
    await _db?.insert('records', {'kind': kind, 'id': id, 'json': jsonEncode(json)}, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> _remove(String kind, String id) async {
    notifyListeners();
    await _db?.delete('records', where: 'kind = ? AND id = ?', whereArgs: [kind, id]);
  }

  Future<void> saveAccount(Account a) {
    _accounts[a.id] = a;
    return _put('account', a.id, a.toJson());
  }

  Future<bool> deleteAccount(String id) async {
    if (_txns.values.any((t) => t.accountId == id || t.toAccountId == id) || _bills.values.any((b) => b.accountId == id)) return false;
    _accounts.remove(id);
    await _remove('account', id);
    return true;
  }

  Future<int> importAll(List<Account> accounts, List<Txn> txns) async {
    final fresh = txns.where((t) => !_txns.containsKey(t.id)).toList();
    final needed = {for (final t in fresh) ...[t.accountId, t.toAccountId]};
    final batch = _db?.batch();
    void put(String kind, String id, Map<String, Object?> json) =>
        batch?.insert('records', {'kind': kind, 'id': id, 'json': jsonEncode(json)}, conflictAlgorithm: ConflictAlgorithm.replace);
    for (final a in accounts) {
      if (_accounts.containsKey(a.id) || !needed.contains(a.id)) continue;
      put('account', a.id, a.toJson());
    }
    for (final t in fresh) {
      put('txn', t.id, t.toJson());
    }
    await batch?.commit(noResult: true);
    for (final a in accounts) {
      if (needed.contains(a.id)) _accounts.putIfAbsent(a.id, () => a);
    }
    for (final t in fresh) {
      _txns[t.id] = t;
    }
    notifyListeners();
    return fresh.length;
  }

  Future<void> saveTxn(Txn t) {
    _txns[t.id] = t;
    return _put('txn', t.id, t.toJson());
  }

  Future<void> deleteTxn(String id) {
    _txns.remove(id);
    return _remove('txn', id);
  }

  Future<void> saveBill(Bill b) {
    _bills[b.id] = b;
    return _put('bill', b.id, b.toJson());
  }

  Future<void> deleteBill(String id) {
    _bills.remove(id);
    return _remove('bill', id);
  }

  Future<void> saveBudget(Budget b) {
    _budgets[b.id] = b;
    return _put('budget', b.id, b.toJson());
  }

  Future<void> deleteBudget(String id) {
    _budgets.remove(id);
    return _remove('budget', id);
  }

  Future<void> payBill(Bill b, {DateTime? on}) async {
    final date = on ?? DateTime.now();
    await saveTxn(Txn(kind: TxnKind.expense, amount: b.amount, date: date, accountId: b.accountId, category: 'Bills', note: b.name));
    if (b.everyMonths == 0) {
      await saveBill(Bill(id: b.id, name: b.name, amount: b.amount, due: b.due, everyMonths: 0, anchorDay: b.anchorDay, accountId: b.accountId, autopay: b.autopay, subscription: b.subscription, paidOn: date));
    } else {
      await saveBill(Bill(id: b.id, name: b.name, amount: b.amount, due: nextDue(b), everyMonths: b.everyMonths, anchorDay: b.anchorDay, accountId: b.accountId, autopay: b.autopay, subscription: b.subscription));
    }
  }

  Future<void> setTheme(ThemeMode mode) {
    themeMode = mode;
    return _put('setting', 'theme', {'theme': mode.name});
  }
}
