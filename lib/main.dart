import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'home_widgets.dart';
import 'kosh.dart';
import 'screens/add_txn.dart';
import 'screens/analytics.dart';
import 'screens/budgets.dart';
import 'screens/cards.dart';
import 'screens/categories.dart';
import 'screens/home.dart';
import 'screens/transactions.dart';
import 'store.dart';
import 'theme.dart';
import 'widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final Store store;
  try {
    store = await Store.open();
  } catch (e) {
    runApp(MaterialApp(
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: SingleChildScrollView(child: Text('Kasu could not read its data.\n\nYour records are still on this phone. Do not uninstall the app or clear its storage.\n\n$e')),
          ),
        ),
      ),
    ));
    return;
  }
  store.addListener(() => pruneFilters(store));
  syncHomeWidgets(store);
  await _catchUp(store);
  runApp(KasuApp(store: store));
}

Future<void> _catchUp(Store store) async {
  try {
    await store.runRecurring();
  } catch (_) {}
}

class KasuApp extends StatelessWidget {
  const KasuApp({super.key, required this.store});
  final Store store;
  @override
  Widget build(BuildContext context) => StoreScope(
        store: store,
        child: ListenableBuilder(
          listenable: store,
          builder: (context, _) => MaterialApp(
            title: 'Kasu',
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
  static const _screens = [HomeScreen(), CategoriesScreen(), AnalyticsScreen(), TransactionsScreen()];
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () {
      final store = StoreScope.of(context);
      _catchUp(store);
      pushHomeWidgets(store);
      _fromWidget();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _fromWidget());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _fromWidget() async {
    final String? action;
    try {
      action = await widgetChannel.invokeMethod<String>('action');
    } on MissingPluginException {
      return;
    }
    if (!mounted) return;
    if (action == 'home') {
      Navigator.popUntil(context, (route) => route.isFirst || route is PopupRoute || route.settings.name == 'form');
      shellTab.value = 0;
    }
    final screen = switch (action) { 'budgets' => const BudgetsScreen(), 'cards' => const CardsScreen(), _ => null };
    if (screen == null) return;
    var onTop = false;
    Navigator.popUntil(context, (route) {
      onTop = route.settings.name == action;
      return true;
    });
    if (!onTop) await Navigator.push(context, MaterialPageRoute<void>(settings: RouteSettings(name: action), builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: shellTab,
        builder: (context, tab, _) => PopScope(
          canPop: tab == 0,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) shellTab.value = 0;
          },
          child: Scaffold(
            body: SafeArea(child: KeyedSubtree(key: ValueKey(tab), child: _screens[tab])),
            floatingActionButton: tab != 3 ? null : FloatingActionButton(tooltip: 'Add transaction', onPressed: () => showAddTxn(context), child: const Icon(Icons.add_rounded)),
            bottomNavigationBar: NavigationBar(
              height: 64,
              selectedIndex: tab,
              onDestinationSelected: (i) => shellTab.value = i,
              destinations: const [
                NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'Home'),
                NavigationDestination(icon: Icon(Icons.data_usage_outlined), selectedIcon: Icon(Icons.data_usage_rounded), label: 'Categories'),
                NavigationDestination(icon: Icon(Icons.insert_chart_outlined), selectedIcon: Icon(Icons.insert_chart_rounded), label: 'Analytics'),
                NavigationDestination(icon: Icon(Icons.assignment_outlined), selectedIcon: Icon(Icons.assignment_rounded), label: 'Transactions'),
              ],
            ),
          ),
        ),
      );
}
