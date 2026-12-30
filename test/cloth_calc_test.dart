import 'package:flutter_test/flutter_test.dart';
import 'package:darzi_manager/logic/cloth_calc.dart';
import 'package:darzi_manager/logic/formatters.dart';
import 'package:darzi_manager/models/customer.dart';
import 'package:darzi_manager/models/order_model.dart';

void main() {
  group('Cloth calculator', () {
    test('one shalwar kameez: 5 meters and Rs 4000', () {
      final meters = ClothCalc.totalMeters(
        GarmentDefaults.cloth['Shalwar Kameez']!,
        1,
      );
      expect(meters, 5);
      expect(ClothCalc.clothCost(meters, 800), 4000);
    });
    test('large size adds 0.25 m per piece', () {
      expect(ClothCalc.totalMeters(5, 2, large: true), 10.5);
      expect(ClothCalc.totalMeters(2.5, 3, large: true), 8.25);
    });
    test(
      'zero rate gives zero cloth cost',
      () => expect(ClothCalc.clothCost(5, 0), 0),
    );
    test('bill and balance', () {
      expect(ClothCalc.bill(10.5, 800, 4000), 12400);
      expect(ClothCalc.balance(12400, 3000), 9400);
      expect(ClothCalc.bill(2.25, 500.25, 100), 1225.56);
    });
    test('exact default set', () {
      expect(GarmentDefaults.cloth.length, 6);
      expect(GarmentDefaults.stitch['3-Piece Suit'], 8000);
      expect(GarmentDefaults.cloth['Waistcoat'], 1.5);
    });
  });
  group('Validation', () {
    test('invalid amount values rejected', () {
      for (final x in ['-1', 'NaN', 'Infinity', '1.2.3', 'abc', '10000001']) {
        expect(parseAmount(x), isNull);
      }
      expect(parseAmount('0'), 0);
      expect(parseAmount('800.50'), 800.5);
      expect(amountError(''), isNull);
      expect(amountError('', required: true), isNotNull);
      expect(amountError('0', positive: true), isNotNull);
    });
    test('quantity is a validated positive integer', () {
      expect(parseQuantity('1'), 1);
      expect(parseQuantity('999'), 999);
      for (final q in ['0', '-1', '1000', '2.5', '']) {
        expect(parseQuantity(q), isNull);
      }
    });
    test('date key is local and ISO', () {
      expect(dateKey(DateTime(2026, 3, 5)), '2026-03-05');
      expect(dateLabel('2026-03-05'), '05 Mar 2026');
    });
  });
  group('Models', () {
    test('Customer handles integer measurement values in SQLite maps', () {
      final customer = Customer.fromMap({
        'id': 1,
        'name': 'Ali',
        'chest': 40,
        'sleeve': 23.5,
      });
      expect(customer.chest, 40.0);
      expect(customer.sleeve, 23.5);
      expect(customer.phone, '');
      expect(customer.toMap()['shirt_length'], 0);
    });
    test('Order map, totals and statuses', () {
      const order = OrderModel(
        id: 7,
        customerId: 1,
        garment: 'Kurta',
        quantity: 2,
        clothMeters: 5,
        ratePerMeter: 800,
        stitchingCharge: 3000,
        advance: 2000,
        deliveryDate: '2026-12-19',
      );
      final read = OrderModel.fromMap(order.toMap());
      expect(read.total, 7000);
      expect(read.clothCost, 4000);
      expect(read.balance, 5000);
      expect(read.status, OrderStatus.pending);
      expect(OrderStatus.next(read.status), OrderStatus.ready);
      expect(OrderStatus.next(OrderStatus.ready), OrderStatus.delivered);
      expect(OrderStatus.next(OrderStatus.delivered), isNull);
    });
  });
}
