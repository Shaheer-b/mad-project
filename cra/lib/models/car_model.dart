import 'package:equatable/equatable.dart';

class CarModel extends Equatable {
  final String carId;
  final String brand;
  final String model;
  final int year;
  final String vehicleType; // Sedan, SUV, Luxury, etc.
  final String fuelType; // Petrol, Diesel, Electric, Hybrid
  final String transmission; // Automatic, Manual
  final int seats;
  final double pricePerDay;
  final List<String> features; // ['AC', 'Bluetooth', 'GPS', etc.]
  final List<String> images; // List of Base64 strings
  final bool isAvailable;
  final String location; // Pickup/Drop-off location
  final String description;
  final double rating; // Average rating
  final int reviewCount;
  // Additional car specifications
  final double? horsepower; // Horsepower (HP)
  final double? fuelConsumption; // Average fuel consumption (km/L or L/100km)
  final double? engineSize; // Engine size in liters
  final int? mileage; // Current mileage/odometer reading
  final String? color; // Car color
  final String? bodyType; // Body type (Coupe, Convertible, Wagon, etc.)
  final int? doors; // Number of doors
  final String? driveType; // FWD, RWD, AWD, 4WD

  const CarModel({
    required this.carId,
    required this.brand,
    required this.model,
    required this.year,
    required this.vehicleType,
    required this.fuelType,
    required this.transmission,
    required this.seats,
    required this.pricePerDay,
    this.features = const [],
    this.images = const [],
    this.isAvailable = true,
    this.location = '',
    this.description = '',
    this.rating = 0.0,
    this.reviewCount = 0,
    this.horsepower,
    this.fuelConsumption,
    this.engineSize,
    this.mileage,
    this.color,
    this.bodyType,
    this.doors,
    this.driveType,
  });

  String get name => '$brand $model';

  Map<String, dynamic> toMap() {
    return {
      'brand': brand,
      'model': model,
      'year': year,
      'vehicleType': vehicleType,
      'fuelType': fuelType,
      'transmission': transmission,
      'seats': seats,
      'pricePerDay': pricePerDay,
      'features': features,
      'images': images,
      'isAvailable': isAvailable,
      'location': location,
      'description': description,
      'rating': rating,
      'reviewCount': reviewCount,
      'horsepower': horsepower,
      'fuelConsumption': fuelConsumption,
      'engineSize': engineSize,
      'mileage': mileage,
      'color': color,
      'bodyType': bodyType,
      'doors': doors,
      'driveType': driveType,
    };
  }

  factory CarModel.fromDoc(String id, Map<String, dynamic> data) {
    return CarModel(
      carId: id,
      brand: data['brand'] ?? '',
      model: data['model'] ?? '',
      year: data['year'] ?? 0,
      vehicleType: data['vehicleType'] ?? '',
      fuelType: data['fuelType'] ?? '',
      transmission: data['transmission'] ?? '',
      seats: data['seats'] ?? 4,
      pricePerDay: (data['pricePerDay'] ?? 0).toDouble(),
      features: List<String>.from(data['features'] ?? []),
      images: List<String>.from(data['images'] ?? []),
      isAvailable: data['isAvailable'] ?? true,
      location: data['location'] ?? '',
      description: data['description'] ?? '',
      rating: (data['rating'] ?? 0).toDouble(),
      reviewCount: data['reviewCount'] ?? 0,
      horsepower: data['horsepower'] != null ? (data['horsepower'] as num).toDouble() : null,
      fuelConsumption: data['fuelConsumption'] != null ? (data['fuelConsumption'] as num).toDouble() : null,
      engineSize: data['engineSize'] != null ? (data['engineSize'] as num).toDouble() : null,
      mileage: data['mileage'] as int?,
      color: data['color'] as String?,
      bodyType: data['bodyType'] as String?,
      doors: data['doors'] as int?,
      driveType: data['driveType'] as String?,
    );
  }

  CarModel copyWith({
    String? brand,
    String? model,
    int? year,
    String? vehicleType,
    String? fuelType,
    String? transmission,
    int? seats,
    double? pricePerDay,
    List<String>? features,
    List<String>? images,
    bool? isAvailable,
    String? location,
    String? description,
    double? rating,
    int? reviewCount,
    double? horsepower,
    double? fuelConsumption,
    double? engineSize,
    int? mileage,
    String? color,
    String? bodyType,
    int? doors,
    String? driveType,
  }) {
    return CarModel(
      carId: carId,
      brand: brand ?? this.brand,
      model: model ?? this.model,
      year: year ?? this.year,
      vehicleType: vehicleType ?? this.vehicleType,
      fuelType: fuelType ?? this.fuelType,
      transmission: transmission ?? this.transmission,
      seats: seats ?? this.seats,
      pricePerDay: pricePerDay ?? this.pricePerDay,
      features: features ?? this.features,
      images: images ?? this.images,
      isAvailable: isAvailable ?? this.isAvailable,
      location: location ?? this.location,
      description: description ?? this.description,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      horsepower: horsepower ?? this.horsepower,
      fuelConsumption: fuelConsumption ?? this.fuelConsumption,
      engineSize: engineSize ?? this.engineSize,
      mileage: mileage ?? this.mileage,
      color: color ?? this.color,
      bodyType: bodyType ?? this.bodyType,
      doors: doors ?? this.doors,
      driveType: driveType ?? this.driveType,
    );
  }

  @override
  List<Object?> get props => [
        carId,
        brand,
        model,
        year,
        vehicleType,
        fuelType,
        transmission,
        seats,
        pricePerDay,
        features,
        images,
        isAvailable,
        location,
        description,
        rating,
        reviewCount,
        horsepower,
        fuelConsumption,
        engineSize,
        mileage,
        color,
        bodyType,
        doors,
        driveType,
      ];
}

