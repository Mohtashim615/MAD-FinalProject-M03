import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../logic/cloth_calc.dart';
import '../logic/formatters.dart';
import '../models/customer.dart';
import '../models/order_model.dart';
import '../widgets/common.dart';
import 'customer_form_screen.dart';

class NewOrderScreen extends StatefulWidget {
  final OrderDraft? draft;
  final int? customerId;
  final VoidCallback? onCustomerChanged;
  const NewOrderScreen({
    super.key,
    this.draft,
    this.customerId,
    this.onCustomerChanged,
  });
  @override
  State<NewOrderScreen> createState() => _NewOrderScreenState();
}

class _NewOrderScreenState extends State<NewOrderScreen> {
  final form = GlobalKey<FormState>();
  late final TextEditingController quantity, rate;
  final stitching = TextEditingController();
  final advance = TextEditingController(text: '0');
  late String garment;
  late bool large;
  int? customerId;
  DateTime delivery = DateUtils.dateOnly(DateTime.now());
  GarmentDefaults defaults = const GarmentDefaults();
  List<Customer> customers = [];
  bool loading = true, error = false, saving = false, customStitch = false;
  final db = DatabaseHelper.instance;
  @override
  void initState() {
    super.initState();
    garment = widget.draft?.garment ?? 'Shalwar Kameez';
    large = widget.draft?.large ?? false;
    quantity = TextEditingController(
      text: (widget.draft?.quantity ?? 1).toString(),
    );
    rate = TextEditingController(
      text: widget.draft == null ? '' : numberText(widget.draft!.rate),
    );
    customerId = widget.customerId;
    load();
  }

  @override
  void dispose() {
    quantity.dispose();
    rate.dispose();
    stitching.dispose();
    advance.dispose();
    super.dispose();
  }

  int get qty => parseQuantity(quantity.text) ?? 0;
  double get meters =>
      ClothCalc.totalMeters(defaults.clothRates[garment]!, qty, large: large);
  double get clothRate => parseAmount(rate.text) ?? 0;
  double get stitchingCharge => parseAmount(stitching.text) ?? 0;
  double get advancePaid => parseAmount(advance.text) ?? 0;
  double get total => ClothCalc.bill(meters, clothRate, stitchingCharge);
  double get balance => ClothCalc.balance(total, advancePaid);

  void defaultStitch() {
    if (!customStitch)
      stitching.text = numberText(defaults.stitchRates[garment]! * qty);
  }

  Future<void> load() async {
    if (!loading)
      setState(() {
        loading = true;
        error = false;
      });
    try {
      final settings = await db.getDefaults();
      final rows = await db.getCustomers();
      if (mounted)
        setState(() {
          defaults = settings;
          customers = rows;
          if (!customers.any((c) => c.id == customerId)) customerId = null;
          defaultStitch();
          loading = false;
          error = false;
        });
    } catch (_) {
      if (mounted)
        setState(() {
          loading = false;
          error = true;
        });
    }
  }

  Future<void> addCustomer() async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const CustomerFormScreen()),
    );
    if (changed == true && mounted) {
      widget.onCustomerChanged?.call();
      final previous = customers.map((c) => c.id).toSet();
      await load();
      if (!mounted) return;
      final added = customers.where((c) => !previous.contains(c.id)).toList();
      if (added.length == 1) setState(() => customerId = added.single.id);
    }
  }

  Future<void> selectCustomer() async {
    final selected = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) =>
          _CustomerPicker(customers: customers, current: customerId),
    );
    if (selected != null && mounted) setState(() => customerId = selected);
  }

  Future<void> pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final result = await showDatePicker(
      context: context,
      initialDate: delivery.isBefore(today) ? today : delivery,
      firstDate: today,
      lastDate: DateTime(today.year + 10, 12, 31),
    );
    if (result != null && mounted) setState(() => delivery = result);
  }

  Future<void> save() async {
    if (saving || !form.currentState!.validate()) return;
    if (customerId == null) {
      notifyUser(context, 'Select a customer first.');
      return;
    }
    if (delivery.isBefore(DateUtils.dateOnly(DateTime.now()))) {
      notifyUser(context, 'Delivery date cannot be in the past.');
      return;
    }
    setState(() => saving = true);
    FocusScope.of(context).unfocus();
    try {
      await db.insertOrder(
        OrderModel(
          customerId: customerId!,
          garment: garment,
          quantity: qty,
          clothMeters: meters,
          ratePerMeter: clothRate,
          stitchingCharge: stitchingCharge,
          advance: advancePaid,
          deliveryDate: dateKey(delivery),
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() => saving = false);
        notifyUser(context, 'Could not save order. Please try again.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final matching = customers.where((c) => c.id == customerId).toList();
    final selected = matching.isEmpty ? null : matching.first;
    return Scaffold(
      appBar: AppBar(title: const Text('New order')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error
          ? LoadError(retry: load)
          : SafeArea(
              child: Form(
                key: form,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SectionTitle('Customer'),
                      const SizedBox(height: 10),
                      SurfacePanel(
                        child: Column(
                          children: [
                            OutlinedButton.icon(
                              onPressed: customers.isEmpty
                                  ? null
                                  : selectCustomer,
                              icon: const Icon(Icons.person_search_outlined),
                              label: SizedBox(
                                width: double.infinity,
                                child: Text(
                                  selected?.name ?? 'Select customer',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton.icon(
                                onPressed: addCustomer,
                                icon: const Icon(Icons.person_add_alt_1),
                                label: const Text('Add customer'),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      const SectionTitle('Garment & cloth'),
                      const SizedBox(height: 10),
                      SurfacePanel(
                        child: Column(
                          children: [
                            DropdownButtonFormField<String>(
                              initialValue: garment,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Garment type',
                              ),
                              items: [
                                for (final g in defaults.clothRates.keys)
                                  DropdownMenuItem(value: g, child: Text(g)),
                              ],
                              onChanged: (v) {
                                if (v != null)
                                  setState(() {
                                    garment = v;
                                    customStitch = false;
                                    defaultStitch();
                                  });
                              },
                            ),
                            const SizedBox(height: 12),
                            QuantityField(
                              controller: quantity,
                              changed: () => setState(defaultStitch),
                            ),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Large size'),
                              subtitle: const Text('Extra 0.25 m per piece'),
                              value: large,
                              onChanged: (v) => setState(() => large = v),
                            ),
                            AmountField(
                              controller: rate,
                              label: 'Rate per meter',
                              suffix: 'PKR',
                              changed: () => setState(() {}),
                            ),
                            const SizedBox(height: 8),
                            BillLine(
                              'Estimated cloth',
                              '${meters.toStringAsFixed(2)} m',
                              emphasized: true,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      const SectionTitle('Charges & delivery'),
                      const SizedBox(height: 10),
                      SurfacePanel(
                        child: Column(
                          children: [
                            AmountField(
                              controller: stitching,
                              label: 'Total stitching charge',
                              suffix: 'PKR',
                              requiredValue: true,
                              changed: () =>
                                  setState(() => customStitch = true),
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: () => setState(() {
                                  customStitch = false;
                                  defaultStitch();
                                }),
                                child: const Text('Use default rate'),
                              ),
                            ),
                            AmountField(
                              controller: advance,
                              label: 'Advance paid',
                              suffix: 'PKR',
                              changed: () => setState(() {}),
                              validator: (v) {
                                final e = amountError(v);
                                if (e != null) return e;
                                return advancePaid > total
                                    ? 'Advance cannot exceed total bill'
                                    : null;
                              },
                            ),
                            const SizedBox(height: 14),
                            OutlinedButton.icon(
                              onPressed: pickDate,
                              icon: const Icon(Icons.calendar_month_outlined),
                              label: SizedBox(
                                width: double.infinity,
                                child: Text(
                                  'Delivery: ${dateLabel(dateKey(delivery))}',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      const SectionTitle('Bill summary'),
                      const SizedBox(height: 10),
                      SurfacePanel(
                        child: Column(
                          children: [
                            BillLine(
                              'Cloth cost',
                              moneyText(ClothCalc.clothCost(meters, clothRate)),
                            ),
                            BillLine('Stitching', moneyText(stitchingCharge)),
                            const Divider(),
                            BillLine(
                              'Total bill',
                              moneyText(total),
                              emphasized: true,
                            ),
                            BillLine('Advance', moneyText(advancePaid)),
                            const Divider(),
                            BillLine(
                              'Remaining balance',
                              moneyText(balance),
                              emphasized: true,
                            ),
                            if (advancePaid > total)
                              Text(
                                'Advance exceeds the total bill.',
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed: saving ? null : save,
                        icon: const Icon(Icons.save_outlined),
                        label: Text(saving ? 'Saving…' : 'Save order'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

class _CustomerPicker extends StatefulWidget {
  final List<Customer> customers;
  final int? current;
  const _CustomerPicker({required this.customers, required this.current});
  @override
  State<_CustomerPicker> createState() => _CustomerPickerState();
}

class _CustomerPickerState extends State<_CustomerPicker> {
  String query = '';
  @override
  Widget build(BuildContext context) {
    final rows = widget.customers
        .where(
          (c) =>
              c.name.toLowerCase().contains(query.toLowerCase()) ||
              c.phone.contains(query),
        )
        .toList();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * .62,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: TextField(
                decoration: const InputDecoration(
                  labelText: 'Search customers',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (v) => setState(() => query = v.trim()),
              ),
            ),
            Expanded(
              child: rows.isEmpty
                  ? const Center(child: Text('No matching customers'))
                  : ListView.builder(
                      itemCount: rows.length,
                      itemBuilder: (_, i) {
                        final c = rows[i];
                        return ListTile(
                          title: Text(c.name),
                          subtitle: Text(c.phone),
                          trailing: c.id == widget.current
                              ? const Icon(Icons.check_circle)
                              : const Icon(Icons.chevron_right),
                          onTap: () => Navigator.pop(context, c.id),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
