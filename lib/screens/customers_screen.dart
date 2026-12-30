import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../models/customer.dart';
import '../widgets/common.dart';
import 'customer_form_screen.dart';
import 'customer_detail_screen.dart';

class CustomersScreen extends StatefulWidget {
  final int revision;
  final VoidCallback onChanged;
  const CustomersScreen({
    super.key,
    required this.revision,
    required this.onChanged,
  });
  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  final search = TextEditingController();
  List<Customer> customers = [];
  bool loading = true, error = false;
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void didUpdateWidget(covariant CustomersScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.revision != widget.revision) load();
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  int generation = 0;
  Future<void> load() async {
    final request = ++generation;
    setState(() {
      loading = true;
      error = false;
    });
    try {
      final rows = await DatabaseHelper.instance.getCustomers();
      if (mounted && request == generation)
        setState(() {
          customers = rows;
          loading = false;
        });
    } catch (_) {
      if (mounted && request == generation)
        setState(() {
          error = true;
          loading = false;
        });
    }
  }

  Future<void> add() async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const CustomerFormScreen()),
    );
    if (changed == true && mounted) {
      widget.onChanged();
      notifyUser(context, 'Customer added');
    }
  }

  Future<void> detail(Customer c) async {
    final deleted = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => CustomerDetailScreen(
          customerId: c.id!,
          onChanged: widget.onChanged,
        ),
      ),
    );
    if (deleted == true && mounted) notifyUser(context, 'Customer deleted');
  }

  @override
  Widget build(BuildContext context) {
    final q = search.text.trim().toLowerCase();
    final filtered = customers
        .where((c) => c.name.toLowerCase().contains(q) || c.phone.contains(q))
        .toList();
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Customers'),
        actions: [
          IconButton(
            onPressed: add,
            icon: const Icon(Icons.person_add_alt_1_outlined),
            tooltip: 'Add customer',
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: TextField(
                controller: search,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Search name or phone',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: q.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () => setState(search.clear),
                          icon: const Icon(Icons.close),
                          tooltip: 'Clear search',
                        ),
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
                  child: filtered.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(20),
                          children: [
                            EmptyPanel(
                              icon: Icons.people_outline,
                              title: q.isEmpty
                                  ? 'No customers yet'
                                  : 'No matching customers',
                              detail: q.isEmpty
                                  ? 'Add your first customer and save their measurements.'
                                  : 'Try a different name or phone number.',
                              action: q.isEmpty
                                  ? FilledButton.icon(
                                      onPressed: add,
                                      icon: const Icon(Icons.add),
                                      label: const Text('Add customer'),
                                    )
                                  : null,
                            ),
                          ],
                        )
                      : ListView.separated(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 9),
                          itemBuilder: (_, index) {
                            final c = filtered[index];
                            return Material(
                              color: scheme.surface,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                                side: BorderSide(color: scheme.outlineVariant),
                              ),
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 15,
                                  vertical: 8,
                                ),
                                onTap: () => detail(c),
                                leading: CircleAvatar(
                                  backgroundColor: scheme.primaryContainer,
                                  foregroundColor: scheme.onPrimaryContainer,
                                  child: Text(
                                    c.name.characters.first.toUpperCase(),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                title: Text(
                                  c.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                subtitle: Text(
                                  c.phone.isEmpty ? 'No phone number' : c.phone,
                                ),
                                trailing: const Icon(Icons.chevron_right),
                              ),
                            );
                          },
                        ),
                ),
              ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'customersFab',
        onPressed: add,
        icon: const Icon(Icons.add),
        label: const Text('Customer'),
      ),
    );
  }
}
