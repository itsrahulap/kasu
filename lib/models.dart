import 'package:flutter/material.dart';

enum AccountType { bank, cash, card }

enum TxnKind { income, expense, transfer }

int _id = DateTime.now().microsecondsSinceEpoch;
String newId() => '${_id++}';

String _day(DateTime d) => d.toIso8601String();
DateTime _date(Object? s) => DateTime.parse(s as String);

class Account {
  Account({String? id, required this.name, required this.type, this.opening = 0, this.limit = 0, this.statementDay = 1, this.dueDay = 1, this.last4 = ''}) : id = id ?? newId();
  final String id, name, last4;
  final AccountType type;
  final int opening, limit, statementDay, dueDay;

  Map<String, Object?> toJson() => {'id': id, 'name': name, 'type': type.name, 'opening': opening, 'limit': limit, 'statementDay': statementDay, 'dueDay': dueDay, 'last4': last4};
  factory Account.fromJson(Map<String, Object?> j) => Account(
      id: j['id'] as String, name: j['name'] as String, type: AccountType.values.byName(j['type'] as String),
      opening: j['opening'] as int, limit: j['limit'] as int, statementDay: j['statementDay'] as int, dueDay: j['dueDay'] as int, last4: j['last4'] as String);
}

class Txn {
  Txn({String? id, required this.kind, required this.amount, required this.date, required this.accountId, this.toAccountId, this.category = 'Other', this.sub = '', this.note = '', this.salary = false}) : id = id ?? newId();
  final String id, accountId, category, sub, note;
  final String? toAccountId;
  final TxnKind kind;
  final int amount;
  final DateTime date;
  final bool salary;

  Map<String, Object?> toJson() => {'id': id, 'kind': kind.name, 'amount': amount, 'date': _day(date), 'accountId': accountId, 'toAccountId': toAccountId, 'category': category, 'sub': sub, 'note': note, 'salary': salary};
  factory Txn.fromJson(Map<String, Object?> j) => Txn(
      id: j['id'] as String, kind: TxnKind.values.byName(j['kind'] as String), amount: j['amount'] as int, date: _date(j['date']),
      accountId: j['accountId'] as String, toAccountId: j['toAccountId'] as String?, category: j['category'] as String, sub: j['sub'] as String, note: j['note'] as String, salary: j['salary'] as bool);
}

class Bill {
  Bill({String? id, required this.name, required this.amount, required this.due, this.everyMonths = 1, int? anchorDay, required this.accountId, this.autopay = false, this.subscription = false, this.paidOn})
      : id = id ?? newId(),
        anchorDay = anchorDay ?? due.day;
  final String id, name, accountId;
  final int amount, everyMonths, anchorDay;
  final DateTime due;
  final DateTime? paidOn;
  final bool autopay, subscription;

  Map<String, Object?> toJson() => {'id': id, 'name': name, 'amount': amount, 'due': _day(due), 'everyMonths': everyMonths, 'anchorDay': anchorDay, 'accountId': accountId, 'autopay': autopay, 'subscription': subscription, 'paidOn': paidOn == null ? null : _day(paidOn!)};
  factory Bill.fromJson(Map<String, Object?> j) => Bill(
      id: j['id'] as String, name: j['name'] as String, amount: j['amount'] as int, due: _date(j['due']), everyMonths: j['everyMonths'] as int,
      anchorDay: j['anchorDay'] as int, accountId: j['accountId'] as String, autopay: j['autopay'] as bool, subscription: j['subscription'] as bool,
      paidOn: j['paidOn'] == null ? null : _date(j['paidOn']));
}

class Budget {
  Budget({required this.category, required this.limit});
  final String category;
  final int limit;
  String get id => category;

  Map<String, Object?> toJson() => {'category': category, 'limit': limit};
  factory Budget.fromJson(Map<String, Object?> j) => Budget(category: j['category'] as String, limit: j['limit'] as int);
}

class Category {
  const Category(this.name, this.icon, this.color, this.subs);
  final String name;
  final IconData icon;
  final Color color;
  final List<String> subs;
}

const expenseCategories = [
  Category('Food & Drinks', Icons.restaurant, Color(0xFF1F9D78), ['Daily Food', 'Groceries', 'Delivery', 'Restaurant', 'Snacks']),
  Category('Housing', Icons.home_outlined, Color(0xFF0B6B50), ['Rent', 'Maintenance']),
  Category('Shopping', Icons.shopping_bag_outlined, Color(0xFF3FB68E), ['Online', 'Clothes', 'Electronics']),
  Category('Transport', Icons.directions_car_outlined, Color(0xFF5FA892), ['Fuel', 'Auto', 'Taxi', 'Public', 'Long Distance']),
  Category('Bills', Icons.receipt_long_outlined, Color(0xFF2C7A64), ['Electricity', 'Internet', 'Recharge', 'Water', 'Healthcare', 'Subscriptions']),
  Category('Family', Icons.family_restroom, Color(0xFF3E9E78), []),
  Category('Giving', Icons.volunteer_activism_outlined, Color(0xFF1F9D78), ['Home', 'Family', 'Friends']),
  Category('Leisure', Icons.movie_outlined, Color(0xFF3FB68E), ['Entertainment', 'Hobbies', 'Vacations']),
  Category('Vehicle', Icons.two_wheeler, Color(0xFF5FA892), ['Fuel']),
  Category('Savings', Icons.savings_outlined, Color(0xFF0B6B50), []),
  Category('Split', Icons.call_split, Color(0xFF2C7A64), []),
  Category('Other', Icons.category_outlined, Color(0xFF6E8781), []),
];

const incomeCategories = [
  Category('Salary', Icons.work_outline, Color(0xFF0B6B50), []),
  Category('Credit Card', Icons.credit_score, Color(0xFF1F9D78), ['Ruppey', 'EMI']),
  Category('Gifts', Icons.card_giftcard, Color(0xFF3FB68E), []),
  Category('Other', Icons.category_outlined, Color(0xFF6E8781), []),
];

Category categoryOf(String name) => [...expenseCategories, ...incomeCategories].firstWhere((c) => c.name == name, orElse: () => expenseCategories.last);
