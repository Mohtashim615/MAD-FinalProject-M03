import 'package:flutter/material.dart';

import '../models/order_model.dart';
import '../logic/formatters.dart';
import 'common.dart';

class StatusChip extends StatelessWidget {
  final String status;
  const StatusChip(this.status, {super.key});
  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      OrderStatus.ready => const Color(0xFF17634E),
      OrderStatus.delivered => const Color(0xFF505A6C),
      _ => const Color(0xFF965300),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withAlpha(22),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        status,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }
}

class OrderTile extends StatefulWidget {
  final OrderModel order;
  final Future<void> Function(OrderModel)? onAdvance;
  final bool showCustomer;
  const OrderTile({
    super.key,
    required this.order,
    this.onAdvance,
    this.showCustomer = true,
  });
  @override
  State<OrderTile> createState() => _OrderTileState();
}

class _OrderTileState extends State<OrderTile> {
  bool busy = false;
  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final next = OrderStatus.next(order.status);
    final overdue =
        order.deliveryDate.compareTo(dateKey(DateTime.now())) < 0 &&
        order.status != OrderStatus.delivered;
    return SurfacePanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.showCustomer ? order.customerName : order.garment,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.showCustomer
                          ? '${order.garment} · Qty ${order.quantity}'
                          : 'Qty ${order.quantity}',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusChip(order.status),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                Icons.calendar_today_outlined,
                size: 17,
                color: overdue ? Theme.of(context).colorScheme.error : null,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  '${overdue ? 'Overdue' : 'Delivery'}: ${dateLabel(order.deliveryDate)}',
                  style: TextStyle(
                    color: overdue ? Theme.of(context).colorScheme.error : null,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 24),
          BillLine('Total bill', moneyText(order.total)),
          BillLine('Advance', moneyText(order.advance)),
          BillLine('Balance', moneyText(order.balance), emphasized: true),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            childrenPadding: EdgeInsets.zero,
            title: const Text('Order details', style: TextStyle(fontSize: 14)),
            children: [
              BillLine('Order number', '#${order.id}'),
              BillLine('Cloth', '${numberText(order.clothMeters)} m'),
              BillLine('Rate / meter', moneyText(order.ratePerMeter)),
              BillLine('Cloth cost', moneyText(order.clothCost)),
              BillLine('Stitching', moneyText(order.stitchingCharge)),
            ],
          ),
          if (next != null && widget.onAdvance != null) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: busy
                    ? null
                    : () async {
                        if (next == OrderStatus.delivered) {
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('Mark as delivered?'),
                              content: Text(
                                'Confirm the garment has been handed to the customer. Recorded advance and balance will not change.${order.balance > 0 ? ' Outstanding balance: ${moneyText(order.balance)}.' : ''}',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, false),
                                  child: const Text('Cancel'),
                                ),
                                FilledButton(
                                  onPressed: () => Navigator.pop(ctx, true),
                                  child: const Text('Confirm'),
                                ),
                              ],
                            ),
                          );
                          if (confirmed != true || !mounted) return;
                        }
                        setState(() => busy = true);
                        try {
                          await widget.onAdvance!(order);
                        } finally {
                          if (mounted) setState(() => busy = false);
                        }
                      },
                icon: Icon(
                  next == OrderStatus.ready
                      ? Icons.check_circle_outline
                      : Icons.inventory_2_outlined,
                ),
                label: Text(busy ? 'Updating…' : 'Mark as $next'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
