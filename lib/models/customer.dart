class Customer {
  final int? id;
  final String name;
  final String phone;
  final double chest, waist, shoulder, sleeve, neck;
  final double shirtLength, trouserLength, trouserWaist;

  const Customer({
    this.id,
    required this.name,
    this.phone = '',
    this.chest = 0,
    this.waist = 0,
    this.shoulder = 0,
    this.sleeve = 0,
    this.neck = 0,
    this.shirtLength = 0,
    this.trouserLength = 0,
    this.trouserWaist = 0,
  });

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'name': name,
    'phone': phone,
    'chest': chest,
    'waist': waist,
    'shoulder': shoulder,
    'sleeve': sleeve,
    'neck': neck,
    'shirt_length': shirtLength,
    'trouser_length': trouserLength,
    'trouser_waist': trouserWaist,
  };

  factory Customer.fromMap(Map<String, dynamic> m) {
    double measure(String key) => (m[key] as num?)?.toDouble() ?? 0;
    return Customer(
      id: m['id'] as int,
      name: m['name'] as String,
      phone: m['phone'] as String? ?? '',
      chest: measure('chest'),
      waist: measure('waist'),
      shoulder: measure('shoulder'),
      sleeve: measure('sleeve'),
      neck: measure('neck'),
      shirtLength: measure('shirt_length'),
      trouserLength: measure('trouser_length'),
      trouserWaist: measure('trouser_waist'),
    );
  }

  Map<String, double> get measurements => {
    'Chest': chest,
    'Waist': waist,
    'Shoulder': shoulder,
    'Sleeve': sleeve,
    'Neck': neck,
    'Shirt length': shirtLength,
    'Trouser length': trouserLength,
    'Trouser waist': trouserWaist,
  };
}
