import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../db/database_helper.dart';
import '../models/customer.dart';
import '../logic/formatters.dart';
import '../widgets/common.dart';

class CustomerFormScreen extends StatefulWidget {
  final Customer? customer;
  const CustomerFormScreen({super.key, this.customer});
  @override
  State<CustomerFormScreen> createState() => _CustomerFormScreenState();
}

class _CustomerFormScreenState extends State<CustomerFormScreen> {
  final form = GlobalKey<FormState>();
  late final TextEditingController name, phone;
  late final Map<String, TextEditingController> measures;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    final c = widget.customer ?? const Customer(name: '');
    name = TextEditingController(text: c.name);
    phone = TextEditingController(text: c.phone);
    measures = {
      for (final entry in c.measurements.entries)
        entry.key: TextEditingController(
          text: entry.value == 0 ? '' : numberText(entry.value),
        ),
    };
  }

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    for (final c in measures.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> save() async {
    if (saving || !form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => saving = true);
    double value(String key) => parseAmount(measures[key]!.text) ?? 0;
    final c = Customer(
      id: widget.customer?.id,
      name: name.text.trim(),
      phone: phone.text.trim(),
      chest: value('Chest'),
      waist: value('Waist'),
      shoulder: value('Shoulder'),
      sleeve: value('Sleeve'),
      neck: value('Neck'),
      shirtLength: value('Shirt length'),
      trouserLength: value('Trouser length'),
      trouserWaist: value('Trouser waist'),
    );
    try {
      if (c.id == null) {
        await DatabaseHelper.instance.insertCustomer(c);
      } else {
        await DatabaseHelper.instance.updateCustomer(c);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() => saving = false);
        notifyUser(context, 'Could not save customer. Please try again.');
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.customer == null ? 'Add customer' : 'Edit customer'),
    ),
    body: SafeArea(
      child: Form(
        key: form,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SectionTitle('Customer information'),
              const SizedBox(height: 14),
              TextFormField(
                controller: name,
                decoration: const InputDecoration(
                  labelText: 'Full name *',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                maxLength: 100,
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Name is required' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: phone,
                decoration: const InputDecoration(
                  labelText: 'Phone number (optional)',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(15),
                ],
              ),
              const SizedBox(height: 24),
              const SectionTitle(
                'Measurements',
                subtitle: 'In inches. Leave any unknown measurement blank.',
              ),
              const SizedBox(height: 14),
              SurfacePanel(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth >= 280 ? 2 : 1;
                    const gap = 12.0;
                    final width =
                        (constraints.maxWidth - (columns - 1) * gap) / columns;
                    return Wrap(
                      spacing: gap,
                      runSpacing: gap,
                      children: [
                        for (final key in measures.keys)
                          SizedBox(
                            width: width,
                            child: AmountField(
                              controller: measures[key]!,
                              label: key,
                              suffix: 'in',
                              validator: (v) {
                                final e = amountError(v);
                                if (e != null) return e;
                                if ((parseAmount(v ?? '') ?? 0) > 300)
                                  return 'Max 300 in';
                                return null;
                              },
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: saving ? null : save,
                icon: const Icon(Icons.save_outlined),
                label: Text(saving ? 'Saving…' : 'Save customer'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
