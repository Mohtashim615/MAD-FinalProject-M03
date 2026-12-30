import '../logic/cloth_calc.dart';

class OrderStatus {
  static const pending = 'Pending';
  static const ready = 'Ready';
  static const delivered = 'Delivered';
  static const all = [pending, ready, delivered];
  static String? next(String status) => switch (status) {
    pending => ready,
    ready => delivered,
    _ => null,
  };
}

class OrderModel {
  final int? id;
  final int customerId;
  final String customerName;
  final String garment;
  final int quantity;
  final double clothMeters, ratePerMeter, stitchingCharge, advance;
  final String deliveryDate;
  final String status;

  const OrderModel({
    this.id,
    required this.customerId,
    this.customerName = '',
    required this.garment,
    required this.quantity,
    required this.clothMeters,
    required this.ratePerMeter,
    required this.stitchingCharge,
    this.advance = 0,
    required this.deliveryDate,
    this.status = OrderStatus.pending,
  });

  double get clothCost =>
      ClothCalc.money(ClothCalc.clothCost(clothMeters, ratePerMeter));
  double get total =>
      ClothCalc.bill(clothMeters, ratePerMeter, stitchingCharge);
  double get balance => ClothCalc.balance(total, advance);

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'customer_id': customerId,
    'garment': garment,
    'quantity': quantity,
    'cloth_meters': clothMeters,
    'rate_per_meter': ratePerMeter,
    'stitching_charge': stitchingCharge,
    'advance': advance,
    'delivery_date': deliveryDate,
    'status': status,
  };

  factory OrderModel.fromMap(Map<String, dynamic> m) => OrderModel(
    id: m['id'] as int,
    customerId: m['customer_id'] as int,
    customerName: m['customer_name'] as String? ?? '',
    garment: m['garment'] as String,
    quantity: m['quantity'] as int,
    clothMeters: (m['cloth_meters'] as num).toDouble(),
    ratePerMeter: (m['rate_per_meter'] as num).toDouble(),
    stitchingCharge: (m['stitching_charge'] as num).toDouble(),
    advance: (m['advance'] as num).toDouble(),
    deliveryDate: m['delivery_date'] as String,
    status: m['status'] as String,
  );
}
