import 'package:flutter/material.dart';

import 'screens/add_txn.dart';
import 'screens/analytics.dart';
import 'screens/categories.dart';
import 'screens/home.dart';
import 'screens/transactions.dart';
import 'store.dart';
import 'theme.dart';
import 'widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(HisabApp(store: await Store.open()));
}

class HisabApp extends StatelessWidget {
  const HisabApp({super.key, required this.store});
  final Store store;
  @override
  Widget build(BuildContext context) => StoreScope(
        store: store,
        child: ListenableBuilder(
          listenable: store,
          builder: (context, _) => MaterialApp(
            title: 'Hisab',
            debugShowCheckedModeBanner: false,
            theme: appTheme(Brightness.light),
            darkTheme: appTheme(Brightness.dark),
            themeMode: store.themeMode,
            home: const Shell(),
          ),
        ),
      );
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  var _tab = 0;
  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(child: IndexedStack(index: _tab, children: const [HomeScreen(), CategoriesScreen(), AnalyticsScreen(), TransactionsScreen()])),
        floatingActionButton: _tab == 2 ? null : FloatingActionButton(tooltip: 'Add transaction', onPressed: () => showAddTxn(context), child: const Icon(Icons.add)),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
            NavigationDestination(icon: Icon(Icons.donut_large), label: 'Categories'),
            NavigationDestination(icon: Icon(Icons.insert_chart_outlined), selectedIcon: Icon(Icons.insert_chart), label: 'Analytics'),
            NavigationDestination(icon: Icon(Icons.assignment_outlined), selectedIcon: Icon(Icons.assignment), label: 'Transactions'),
          ],
        ),
      );
}
