class Car {
  final String id;
  final String name;
  final String brand;
  final double pricePerDay;
  final String transmission; // automatic / manual
  final String fuelType; // petrol / diesel / electric / hybrid
  final int seats;
  final String imageBase64;
  final String description;
  final bool available;

  Car({
    required this.id,
    required this.name,
    required this.brand,
    required this.pricePerDay,
    required this.transmission,
    required this.fuelType,
    required this.seats,
    required this.imageBase64,
    required this.description,
    required this.available,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'brand': brand,
      'pricePerDay': pricePerDay,
      'transmission': transmission,
      'fuelType': fuelType,
      'seats': seats,
      'imageBase64': imageBase64,
      'description': description,
      'available': available,
    };
  }

  factory Car.fromDoc(String id, Map<String, dynamic> data) {
    return Car(
      id: id,
      name: data['name'] ?? '',
      brand: data['brand'] ?? '',
      pricePerDay: (data['pricePerDay'] ?? 0).toDouble(),
      transmission: data['transmission'] ?? '',
      fuelType: data['fuelType'] ?? '',
      seats: (data['seats'] ?? 4) as int,
      imageBase64: data['imageBase64'] ?? '',
      description: data['description'] ?? '',
      available: data['available'] ?? true,
    );
  }
}


