import 'package:flutter/material.dart';

import '../models/order_model.dart';
import 'home_screen.dart';
import 'calculator_screen.dart';
import 'customers_screen.dart';
import 'orders_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  int index = 0, revision = 0, settingsRevision = 0, statusRequest = 0;
  String requestedStatus = OrderStatus.pending;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refresh();
  }

  void refresh() {
    if (mounted) setState(() => revision++);
  }

  void openOrders(String status) => setState(() {
    requestedStatus = status;
    statusRequest++;
    index = 3;
  });
  void changeSettings() => setState(() {
    revision++;
    settingsRevision++;
  });
  void selectTab(int value) => setState(() {
    index = value;
    if (value == 0) revision++;
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    body: IndexedStack(
      index: index,
      children: [
        HomeScreen(
          revision: revision,
          onChanged: refresh,
          onCalculate: () => selectTab(1),
          onOrders: openOrders,
          onSettingsChanged: changeSettings,
        ),
        CalculatorScreen(
          revision: settingsRevision,
          onChanged: refresh,
          onOrderSaved: () => openOrders(OrderStatus.pending),
        ),
        CustomersScreen(revision: revision, onChanged: refresh),
        OrdersScreen(
          revision: revision,
          requestedStatus: requestedStatus,
          statusRequest: statusRequest,
          onChanged: refresh,
        ),
      ],
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: index,
      onDestinationSelected: selectTab,
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home),
          label: 'Home',
        ),
        NavigationDestination(
          icon: Icon(Icons.calculate_outlined),
          selectedIcon: Icon(Icons.calculate),
          label: 'Calculator',
        ),
        NavigationDestination(
          icon: Icon(Icons.people_outline),
          selectedIcon: Icon(Icons.people),
          label: 'Customers',
        ),
        NavigationDestination(
          icon: Icon(Icons.receipt_long_outlined),
          selectedIcon: Icon(Icons.receipt_long),
          label: 'Orders',
        ),
      ],
    ),
  );
}
