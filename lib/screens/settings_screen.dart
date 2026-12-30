import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../logic/cloth_calc.dart';
import '../logic/formatters.dart';
import '../widgets/common.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final form = GlobalKey<FormState>();
  final cloth = {
    for (final g in GarmentDefaults.cloth.keys) g: TextEditingController(),
  };
  final stitch = {
    for (final g in GarmentDefaults.stitch.keys) g: TextEditingController(),
  };
  bool loading = true, error = false, saving = false;
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    for (final c in [...cloth.values, ...stitch.values]) {
      c.dispose();
    }
    super.dispose();
  }

  void populate(GarmentDefaults d) {
    for (final g in cloth.keys) {
      cloth[g]!.text = numberText(d.clothRates[g]!);
      stitch[g]!.text = numberText(d.stitchRates[g]!);
    }
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = false;
    });
    try {
      final d = await DatabaseHelper.instance.getDefaults();
      if (mounted)
        setState(() {
          populate(d);
          loading = false;
        });
    } catch (_) {
      if (mounted)
        setState(() {
          loading = false;
          error = true;
        });
    }
  }

  Future<void> save() async {
    if (saving || !form.currentState!.validate()) return;
    setState(() => saving = true);
    try {
      await DatabaseHelper.instance.saveDefaults(
        GarmentDefaults(
          clothRates: {
            for (final g in cloth.keys) g: parseAmount(cloth[g]!.text)!,
          },
          stitchRates: {
            for (final g in stitch.keys) g: parseAmount(stitch[g]!.text)!,
          },
        ),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() => saving = false);
        notifyUser(context, 'Could not save settings.');
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Settings')),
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
                    const SectionTitle(
                      'Default garment rates',
                      subtitle:
                          'Used for new estimates and orders. Existing orders keep their recorded amounts.',
                    ),
                    const SizedBox(height: 12),
                    for (final g in cloth.keys)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: SurfacePanel(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                g,
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 12),
                              AmountField(
                                controller: cloth[g]!,
                                label: 'Cloth per piece',
                                suffix: 'm',
                                requiredValue: true,
                                positive: true,
                              ),
                              const SizedBox(height: 12),
                              AmountField(
                                controller: stitch[g]!,
                                label: 'Stitching per piece',
                                suffix: 'PKR',
                                requiredValue: true,
                              ),
                            ],
                          ),
                        ),
                      ),
                    Text(
                      'Large-size allowance: 0.25 m per piece.',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: saving ? null : save,
                      icon: const Icon(Icons.save_outlined),
                      label: Text(saving ? 'Saving…' : 'Save settings'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: saving
                          ? null
                          : () {
                              setState(() => populate(const GarmentDefaults()));
                              notifyUser(
                                context,
                                'Defaults restored in form. Save to apply.',
                              );
                            },
                      icon: const Icon(Icons.restart_alt),
                      label: const Text('Restore original defaults'),
                    ),
                  ],
                ),
              ),
            ),
          ),
  );
}
