import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../logic/cloth_calc.dart';
import '../logic/formatters.dart';
import '../widgets/common.dart';
import 'new_order_screen.dart';

class CalculatorScreen extends StatefulWidget {
  final int revision;
  final VoidCallback onChanged;
  final VoidCallback onOrderSaved;
  const CalculatorScreen({
    super.key,
    required this.revision,
    required this.onChanged,
    required this.onOrderSaved,
  });
  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  final form = GlobalKey<FormState>();
  final quantity = TextEditingController(text: '1');
  final rate = TextEditingController();
  String garment = 'Shalwar Kameez';
  bool large = false, loading = true, error = false;
  GarmentDefaults defaults = const GarmentDefaults();
  int generation = 0;
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void didUpdateWidget(covariant CalculatorScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.revision != widget.revision) load();
  }

  @override
  void dispose() {
    quantity.dispose();
    rate.dispose();
    super.dispose();
  }

  Future<void> load() async {
    final request = ++generation;
    try {
      final value = await DatabaseHelper.instance.getDefaults();
      if (mounted && request == generation)
        setState(() {
          defaults = value;
          loading = false;
          error = false;
        });
    } catch (_) {
      if (mounted && request == generation)
        setState(() {
          error = true;
          loading = false;
        });
    }
  }

  void refresh() => setState(() {});
  Future<void> saveOrder() async {
    if (!form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => NewOrderScreen(
          onCustomerChanged: widget.onChanged,
          draft: OrderDraft(
            garment: garment,
            quantity: parseQuantity(quantity.text)!,
            large: large,
            rate: parseAmount(rate.text) ?? 0,
          ),
        ),
      ),
    );
    if (result == true && mounted) {
      widget.onChanged();
      widget.onOrderSaved();
      notifyUser(context, 'Order saved to Pending');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final qty = parseQuantity(quantity.text) ?? 0;
    final perPiece = defaults.clothRates[garment]!;
    final meters = ClothCalc.totalMeters(perPiece, qty, large: large);
    final cost = ClothCalc.clothCost(meters, parseAmount(rate.text) ?? 0);
    return Scaffold(
      appBar: AppBar(title: const Text('Cloth calculator')),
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
                      Container(
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          color: colors.primary,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.straighten, color: colors.onPrimary),
                                const SizedBox(width: 8),
                                Text(
                                  'Estimated cloth',
                                  style: TextStyle(
                                    color: colors.onPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              '${meters.toStringAsFixed(2)} m',
                              style: TextStyle(
                                color: colors.onPrimary,
                                fontSize: 43,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -1.3,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Divider(color: colors.onPrimary.withAlpha(70)),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Cloth cost',
                                    style: TextStyle(color: colors.onPrimary),
                                  ),
                                ),
                                Flexible(
                                  child: Text(
                                    moneyText(cost),
                                    textAlign: TextAlign.right,
                                    style: TextStyle(
                                      color: colors.onPrimary,
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      const SectionTitle('Garment details'),
                      const SizedBox(height: 12),
                      SurfacePanel(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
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
                                if (v != null) setState(() => garment = v);
                              },
                            ),
                            const SizedBox(height: 12),
                            QuantityField(
                              controller: quantity,
                              changed: refresh,
                            ),
                            const SizedBox(height: 10),
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text('Large size'),
                              subtitle: const Text('Add 0.25 m per piece'),
                              value: large,
                              onChanged: (v) => setState(() => large = v),
                            ),
                            const Divider(),
                            AmountField(
                              controller: rate,
                              label: 'Cloth rate per meter',
                              suffix: 'PKR',
                              changed: refresh,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Base cloth: ${numberText(perPiece)} m / piece',
                              style: TextStyle(color: colors.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed: saveOrder,
                        icon: const Icon(Icons.receipt_long_outlined),
                        label: const Text('Save as order'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
