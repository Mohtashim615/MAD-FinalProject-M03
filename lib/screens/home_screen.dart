import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../db/database_helper.dart';
import '../logic/formatters.dart';
import '../models/order_model.dart';
import '../widgets/common.dart';
import '../widgets/stat_card.dart';
import '../widgets/order_tile.dart';
import 'customer_form_screen.dart';
import 'new_order_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  final int revision;
  final VoidCallback onChanged, onCalculate, onSettingsChanged;
  final void Function(String) onOrders;
  const HomeScreen({
    super.key,
    required this.revision,
    required this.onChanged,
    required this.onCalculate,
    required this.onOrders,
    required this.onSettingsChanged,
  });
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  DashboardData? data;
  bool loading = true, error = false;
  int generation = 0;
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.revision != widget.revision) load();
  }

  Future<void> load() async {
    final request = ++generation;
    setState(() {
      loading = true;
      error = false;
    });
    try {
      final result = await DatabaseHelper.instance.dashboard(
        dateKey(DateTime.now()),
      );
      if (mounted && request == generation)
        setState(() {
          data = result;
          loading = false;
        });
    } catch (_) {
      if (mounted && request == generation)
        setState(() {
          loading = false;
          error = true;
        });
    }
  }

  Future<void> addCustomer() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const CustomerFormScreen()),
    );
    if (saved == true && mounted) {
      widget.onChanged();
      notifyUser(context, 'Customer added');
    }
  }

  Future<void> addOrder() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => NewOrderScreen(onCustomerChanged: widget.onChanged),
      ),
    );
    if (saved == true && mounted) {
      widget.onChanged();
      widget.onOrders(OrderStatus.pending);
      notifyUser(context, 'Order saved');
    }
  }

  Future<void> settings() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const SettingsScreen()),
    );
    if (saved == true && mounted) {
      widget.onSettingsChanged();
      notifyUser(context, 'Default rates updated');
    }
  }

  Future<void> advance(OrderModel order) async {
    try {
      final changed = await DatabaseHelper.instance.advanceStatus(
        order.id!,
        order.status,
      );
      if (mounted) {
        widget.onChanged();
        notifyUser(
          context,
          changed
              ? 'Order marked ${OrderStatus.next(order.status)}'
              : 'Order already updated.',
        );
      }
    } catch (_) {
      if (mounted) notifyUser(context, 'Could not update order.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final d = data;
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.content_cut, size: 24),
            SizedBox(width: 9),
            Flexible(child: Text('StitchFlow')),
          ],
        ),
        actions: [
          IconButton(
            onPressed: settings,
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
          ),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(color: const Color(0xFF8B1E3F)),
              child:Center(
                child: Text(
                  'Menu',
                  style: TextStyle(color: Colors.white, fontSize: 32),
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.home),
              title: const Text('Home'),
              onTap: () {
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.calculate_outlined),
              title: const Text('Calculator'),
              onTap: () {
                Navigator.pop(context);
                widget.onCalculate();
              },
            ),
            ListTile(
              leading: const Icon(Icons.settings),
              title: const Text('Settings'),
              onTap: () {
                Navigator.pop(context);
                settings();
              },
            ),
          ],
        ),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error || d == null
          ? LoadError(retry: load)
          : SafeArea(
              child: RefreshIndicator(
                onRefresh: load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: colors.primary,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  DateFormat(
                                    'EEEE, d MMMM',
                                  ).format(DateTime.now()),
                                  style: TextStyle(
                                    color: colors.onPrimary.withAlpha(215),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Your shop at a glance',
                                  style: TextStyle(
                                    color: colors.onPrimary,
                                    fontSize: 25,
                                    fontWeight: FontWeight.w800,
                                    height: 1.18,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: colors.onPrimary.withAlpha(25),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Icon(
                              Icons.content_cut,
                              color: colors.onPrimary,
                              size: 33,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    LayoutBuilder(
                      builder: (_, constraints) {
                        final cards = [
                          StatCard(
                            label: 'Due today',
                            count: d.due,
                            icon: Icons.event_available_outlined,
                            color: const Color(0xFF9C561F),
                          ),
                          StatCard(
                            label: 'Pending',
                            count: d.pending,
                            icon: Icons.schedule,
                            color: const Color(0xFF8B1E3F),
                            onTap: () => widget.onOrders(OrderStatus.pending),
                          ),
                          StatCard(
                            label: 'Ready for pickup',
                            count: d.ready,
                            icon: Icons.check_circle_outline,
                            color: const Color(0xFF17634E),
                            onTap: () => widget.onOrders(OrderStatus.ready),
                          ),
                        ];
                        if (constraints.maxWidth < 315) {
                          return Column(
                            children: [
                              for (final card in cards)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: SizedBox(
                                    width: double.infinity,
                                    child: card,
                                  ),
                                ),
                            ],
                          );
                        }
                        return IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (var i = 0; i < cards.length; i++) ...[
                                if (i > 0) const SizedBox(width: 8),
                                Expanded(child: cards[i]),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 24),
                    const SectionTitle('Quick actions'),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: addOrder,
                      icon: const Icon(Icons.add),
                      label: const Text('Create new order'),
                    ),
                    const SizedBox(height: 8),
                    LayoutBuilder(
                      builder: (_, constraints) {
                        final customer = OutlinedButton.icon(
                          onPressed: addCustomer,
                          icon: const Icon(Icons.person_add_alt_1_outlined),
                          label: const Text('Add customer'),
                        );
                        final calc = OutlinedButton.icon(
                          onPressed: widget.onCalculate,
                          icon: const Icon(Icons.calculate_outlined),
                          label: const Text('Calculate cloth'),
                        );
                        return constraints.maxWidth < 340
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  customer,
                                  const SizedBox(height: 8),
                                  calc,
                                ],
                              )
                            : Row(
                                children: [
                                  Expanded(child: customer),
                                  const SizedBox(width: 8),
                                  Expanded(child: calc),
                                ],
                              );
                      },
                    ),
                    const SizedBox(height: 24),
                    SectionTitle('Due today (${d.due})'),
                    const SizedBox(height: 12),
                    if (d.dueOrders.isEmpty)
                      const EmptyPanel(
                        icon: Icons.event_available_outlined,
                        title: 'Nothing due today',
                        detail:
                            'Orders with today’s delivery date will appear here.',
                      ),
                    for (final order in d.dueOrders)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: OrderTile(
                          key: ValueKey(order.id),
                          order: order,
                          onAdvance: advance,
                        ),
                      ),
                  ],
                ),
              ),
            ),
    );
  }
}
