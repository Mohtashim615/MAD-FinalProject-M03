import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../models/order_model.dart';
import '../widgets/common.dart';
import '../widgets/order_tile.dart';
import 'new_order_screen.dart';

class OrdersScreen extends StatefulWidget {
  final int revision;
  final String requestedStatus;
  final int statusRequest;
  final VoidCallback onChanged;
  const OrdersScreen({
    super.key,
    required this.revision,
    required this.onChanged,
    required this.requestedStatus,
    required this.statusRequest,
  });
  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  String status = OrderStatus.pending;
  List<OrderModel> orders = [];
  bool loading = true, error = false;
  int generation = 0;
  @override
  void initState() {
    super.initState();
    status = widget.requestedStatus;
    load();
  }

  @override
  void didUpdateWidget(covariant OrdersScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.statusRequest != widget.statusRequest)
      status = widget.requestedStatus;
    if (oldWidget.revision != widget.revision ||
        oldWidget.statusRequest != widget.statusRequest)
      load();
  }

  Future<void> load() async {
    final request = ++generation;
    setState(() {
      loading = true;
      error = false;
    });
    try {
      final rows = await DatabaseHelper.instance.getOrders(status: status);
      if (mounted && request == generation)
        setState(() {
          orders = rows;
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

  Future<void> add() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => NewOrderScreen(onCustomerChanged: widget.onChanged),
      ),
    );
    if (saved == true && mounted) {
      setState(() => status = OrderStatus.pending);
      widget.onChanged();
      notifyUser(context, 'Order saved to Pending');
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
      if (mounted)
        notifyUser(context, 'Could not update order. Please try again.');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Orders'),
      actions: [
        IconButton(
          onPressed: add,
          icon: const Icon(Icons.add_circle_outline),
          tooltip: 'New order',
        ),
      ],
    ),
    body: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: OrderStatus.pending,
                    label: Text('Pending'),
                  ),
                  ButtonSegment(value: OrderStatus.ready, label: Text('Ready')),
                  ButtonSegment(
                    value: OrderStatus.delivered,
                    label: Text('Delivered'),
                  ),
                ],
                showSelectedIcon: false,
                selected: {status},
                onSelectionChanged: (v) {
                  if (v.single != status) {
                    setState(() => status = v.single);
                    load();
                  }
                },
              ),
            ),
          ),
          if (loading)
            const Expanded(child: Center(child: CircularProgressIndicator()))
          else if (error)
            Expanded(child: LoadError(retry: load))
          else
            Expanded(
              child: RefreshIndicator(
                onRefresh: load,
                child: orders.isEmpty
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(20),
                        children: [
                          EmptyPanel(
                            icon: Icons.receipt_long_outlined,
                            title: 'No ${status.toLowerCase()} orders',
                            detail: status == OrderStatus.pending
                                ? 'Create an order to start tracking stitching and delivery.'
                                : 'Orders will appear here when their status changes.',
                            action: status == OrderStatus.pending
                                ? FilledButton.icon(
                                    onPressed: add,
                                    icon: const Icon(Icons.add),
                                    label: const Text('New order'),
                                  )
                                : null,
                          ),
                        ],
                      )
                    : ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 98),
                        itemCount: orders.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (_, i) => OrderTile(
                          key: ValueKey(orders[i].id),
                          order: orders[i],
                          onAdvance: advance,
                        ),
                      ),
              ),
            ),
        ],
      ),
    ),
    floatingActionButton: FloatingActionButton.extended(
      heroTag: 'ordersFab',
      onPressed: add,
      icon: const Icon(Icons.add),
      label: const Text('Order'),
    ),
  );
}
