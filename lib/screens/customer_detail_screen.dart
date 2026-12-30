import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../models/customer.dart';
import '../models/order_model.dart';
import '../logic/formatters.dart';
import '../widgets/common.dart';
import '../widgets/order_tile.dart';
import 'customer_form_screen.dart';
import 'new_order_screen.dart';

class CustomerDetailScreen extends StatefulWidget {
  final int customerId;
  final VoidCallback onChanged;
  const CustomerDetailScreen({
    super.key,
    required this.customerId,
    required this.onChanged,
  });
  @override
  State<CustomerDetailScreen> createState() => _CustomerDetailScreenState();
}

class _CustomerDetailScreenState extends State<CustomerDetailScreen> {
  Customer? customer;
  List<OrderModel> orders = [];
  bool loading = true, error = false, deleting = false;
  final db = DatabaseHelper.instance;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = false;
    });
    try {
      final c = await db.getCustomer(widget.customerId);
      final history = await db.getOrders(customerId: widget.customerId);
      if (mounted)
        setState(() {
          customer = c;
          orders = history;
          loading = false;
        });
    } catch (_) {
      if (mounted)
        setState(() {
          error = true;
          loading = false;
        });
    }
  }

  Future<void> edit() async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => CustomerFormScreen(customer: customer)),
    );
    if (changed == true && mounted) {
      widget.onChanged();
      notifyUser(context, 'Customer updated');
      await load();
    }
  }

  Future<void> newOrder() async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => NewOrderScreen(
          customerId: widget.customerId,
          onCustomerChanged: widget.onChanged,
        ),
      ),
    );
    if (changed == true && mounted) {
      widget.onChanged();
      notifyUser(context, 'Order saved');
      await load();
    }
  }

  Future<void> remove() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete customer?'),
        content: Text(
          'Delete ${customer!.name}, their measurements and all ${orders.length} associated order records? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    setState(() => deleting = true);
    try {
      await db.deleteCustomer(widget.customerId);
      if (mounted) {
        widget.onChanged();
        Navigator.pop(context, true);
      }
    } catch (_) {
      if (mounted) {
        setState(() => deleting = false);
        notifyUser(context, 'Could not delete customer.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = customer;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Customer profile'),
        actions: [
          if (!loading && !error && c != null) ...[
            IconButton(
              onPressed: deleting ? null : edit,
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Edit customer',
            ),
            IconButton(
              onPressed: deleting ? null : remove,
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Delete customer',
            ),
          ],
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error
          ? LoadError(retry: load)
          : c == null
          ? const Center(child: Text('Customer not found'))
          : SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  SurfacePanel(
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 28,
                          backgroundColor: Theme.of(
                            context,
                          ).colorScheme.primaryContainer,
                          child: const Icon(Icons.person_outline, size: 30),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                c.name,
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                c.phone.isEmpty ? 'No phone number' : c.phone,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: deleting ? null : newOrder,
                    icon: const Icon(Icons.add),
                    label: const Text('New order'),
                  ),
                  const SizedBox(height: 24),
                  const SectionTitle(
                    'Measurements',
                    subtitle: 'All values in inches',
                  ),
                  const SizedBox(height: 12),
                  SurfacePanel(
                    child: Column(
                      children: [
                        for (final entry in c.measurements.entries)
                          BillLine(
                            entry.key,
                            entry.value == 0
                                ? '—'
                                : '${numberText(entry.value)} in',
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  SectionTitle('Order history (${orders.length})'),
                  const SizedBox(height: 12),
                  if (orders.isEmpty)
                    const EmptyPanel(
                      icon: Icons.receipt_long_outlined,
                      title: 'No orders yet',
                      detail:
                          'Orders created for this customer will appear here.',
                    ),
                  for (final order in orders)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: OrderTile(
                        key: ValueKey(order.id),
                        order: order,
                        showCustomer: false,
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}
