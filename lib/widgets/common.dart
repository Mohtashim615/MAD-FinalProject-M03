import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../logic/formatters.dart';

void notifyUser(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
    );
}

class SectionTitle extends StatelessWidget {
  final String title;
  final String? subtitle;
  const SectionTitle(this.title, {super.key, this.subtitle});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: Theme.of(
          context,
        ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
      ),
      if (subtitle != null) ...[
        const SizedBox(height: 4),
        Text(
          subtitle!,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    ],
  );
}

class SurfacePanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const SurfacePanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });
  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme;
    return Material(
      color: color.surface,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: color.outlineVariant),
        borderRadius: BorderRadius.circular(20),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding, child: child),
    );
  }
}

class EmptyPanel extends StatelessWidget {
  final IconData icon;
  final String title;
  final String detail;
  final Widget? action;
  const EmptyPanel({
    super.key,
    required this.icon,
    required this.title,
    required this.detail,
    this.action,
  });
  @override
  Widget build(BuildContext context) => SurfacePanel(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 6),
      child: Column(
        children: [
          Icon(icon, size: 38, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 5),
          Text(
            detail,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    ),
  );
}

class LoadError extends StatelessWidget {
  final VoidCallback retry;
  const LoadError({super.key, required this.retry});
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: EmptyPanel(
        icon: Icons.error_outline,
        title: 'Could not load data',
        detail: 'Please try again. Your saved records have not been changed.',
        action: OutlinedButton.icon(
          onPressed: retry,
          icon: const Icon(Icons.refresh),
          label: const Text('Retry'),
        ),
      ),
    ),
  );
}

class AmountField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? suffix;
  final VoidCallback? changed;
  final bool requiredValue, positive;
  final String? Function(String?)? validator;
  const AmountField({
    super.key,
    required this.controller,
    required this.label,
    this.suffix,
    this.changed,
    this.requiredValue = false,
    this.positive = false,
    this.validator,
  });
  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    decoration: InputDecoration(labelText: label, suffixText: suffix),
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    textInputAction: TextInputAction.next,
    inputFormatters: [
      TextInputFormatter.withFunction(
        (oldValue, newValue) =>
            RegExp(r'^\d{0,9}(\.\d{0,2})?$').hasMatch(newValue.text)
            ? newValue
            : oldValue,
      ),
      LengthLimitingTextInputFormatter(12),
    ],
    validator:
        validator ??
        (v) => amountError(v, required: requiredValue, positive: positive),
    onChanged: (_) => changed?.call(),
  );
}

class QuantityField extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback changed;
  const QuantityField({
    super.key,
    required this.controller,
    required this.changed,
  });
  void step(int delta) {
    final current = parseQuantity(controller.text) ?? 1;
    controller.text = (current + delta).clamp(1, 999).toString();
    changed();
  }

  @override
  Widget build(BuildContext context) => Row(
    children: [
      IconButton.outlined(
        onPressed: () => step(-1),
        icon: const Icon(Icons.remove),
        tooltip: 'Decrease quantity',
      ),
      const SizedBox(width: 8),
      Expanded(
        child: TextFormField(
          controller: controller,
          textAlign: TextAlign.center,
          decoration: const InputDecoration(labelText: 'Quantity'),
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(3),
          ],
          validator: (v) =>
              parseQuantity(v ?? '') == null ? 'Enter 1–999' : null,
          onChanged: (_) => changed(),
        ),
      ),
      const SizedBox(width: 8),
      IconButton.outlined(
        onPressed: () => step(1),
        icon: const Icon(Icons.add),
        tooltip: 'Increase quantity',
      ),
    ],
  );
}

class BillLine extends StatelessWidget {
  final String label;
  final String value;
  final bool emphasized;
  const BillLine(this.label, this.value, {super.key, this.emphasized = false});
  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(label, style: TextStyle(color: color.onSurfaceVariant)),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                color: emphasized ? color.primary : color.onSurface,
                fontWeight: emphasized ? FontWeight.w800 : FontWeight.w600,
                fontSize: emphasized ? 19 : 15,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
