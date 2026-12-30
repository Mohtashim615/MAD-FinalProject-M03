/// Default values from the development specification, editable in Settings.
class GarmentDefaults {
  static const cloth = <String, double>{
    'Shalwar Kameez': 5.0,
    'Kurta': 2.5,
    'Waistcoat': 1.5,
    'Pant': 1.5,
    'Shirt': 2.0,
    '3-Piece Suit': 3.5,
  };
  static const stitch = <String, double>{
    'Shalwar Kameez': 2000,
    'Kurta': 1500,
    'Waistcoat': 1800,
    'Pant': 1200,
    'Shirt': 1000,
    '3-Piece Suit': 8000,
  };
  final Map<String, double> clothRates;
  final Map<String, double> stitchRates;
  const GarmentDefaults({this.clothRates = cloth, this.stitchRates = stitch});
}

class ClothCalc {
  static const double largeExtra = 0.25;

  static double totalMeters(
    double perPiece,
    int quantity, {
    bool large = false,
  }) => (perPiece + (large ? largeExtra : 0)) * quantity;

  static double clothCost(double meters, double rate) => meters * rate;

  static double money(double amount) => (amount * 100).roundToDouble() / 100;
  static double bill(double meters, double rate, double stitching) =>
      money(clothCost(meters, rate) + stitching);
  static double balance(double total, double advance) => money(total - advance);
}

/// Values passed from Calculator to New Order, without changing settings.
class OrderDraft {
  final String garment;
  final int quantity;
  final bool large;
  final double rate;
  const OrderDraft({
    required this.garment,
    required this.quantity,
    required this.large,
    required this.rate,
  });
}
