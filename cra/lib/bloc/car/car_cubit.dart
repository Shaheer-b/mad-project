import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';

import '../../models/car_model.dart';
import '../../services/firestore_service.dart';

part 'car_state.dart';

class CarCubit extends Cubit<CarState> {
  final FirestoreService _firestore;

  CarCubit(this._firestore) : super(CarInitial());

  Stream<List<CarModel>> streamCars({
    String? vehicleType,
    String? fuelType,
    String? transmission,
    int? minSeats,
    double? minPrice,
    double? maxPrice,
    String? searchQuery,
    bool? availableOnly,
  }) {
    return _firestore.streamCars(
      vehicleType: vehicleType,
      fuelType: fuelType,
      transmission: transmission,
      minSeats: minSeats,
      minPrice: minPrice,
      maxPrice: maxPrice,
      searchQuery: searchQuery,
      availableOnly: availableOnly,
    );
  }

  Future<CarModel?> getCarById(String carId) async {
    try {
      print('🔄 [CarCubit] Fetching car with ID: $carId');
      final car = await _firestore.getCarById(carId);
      if (car != null) {
        print('✅ [CarCubit] Car fetched successfully: ${car.name}');
      } else {
        print('⚠️ [CarCubit] Car not found: $carId');
      }
      return car;
    } catch (e, stackTrace) {
      print('❌ [CarCubit] Error fetching car by ID: $e');
      print('📍 Stack trace: $stackTrace');
      emit(CarError(e.toString()));
      return null;
    }
  }

  /// Stream a single car by ID (for real-time updates)
  Stream<CarModel?> streamCarById(String carId) {
    return _firestore.streamCarById(carId);
  }

  Future<void> addCar(CarModel car) async {
    emit(CarLoading());
    try {
      print('🔄 [CarCubit] Adding new car: ${car.name}');
      await _firestore.addOrUpdateCar(car);
      print('✅ [CarCubit] Car added successfully: ${car.name}');
      emit(CarSuccess('Car added successfully'));
    } catch (e, stackTrace) {
      print('❌ [CarCubit] Error adding car: $e');
      print('📍 Stack trace: $stackTrace');
      emit(CarError(e.toString()));
    }
  }

  Future<void> updateCar(CarModel car) async {
    emit(CarLoading());
    try {
      print('🔄 [CarCubit] Updating car: ${car.carId}');
      await _firestore.addOrUpdateCar(car);
      print('✅ [CarCubit] Car updated successfully: ${car.name}');
      emit(CarSuccess('Car updated successfully'));
    } catch (e, stackTrace) {
      print('❌ [CarCubit] Error updating car: $e');
      print('📍 Stack trace: $stackTrace');
      emit(CarError(e.toString()));
    }
  }

  Future<void> deleteCar(String carId) async {
    emit(CarLoading());
    try {
      print('🔄 [CarCubit] Deleting car: $carId');
      await _firestore.deleteCar(carId);
      print('✅ [CarCubit] Car deleted successfully: $carId');
      emit(CarSuccess('Car deleted successfully'));
    } catch (e, stackTrace) {
      print('❌ [CarCubit] Error deleting car: $e');
      print('📍 Stack trace: $stackTrace');
      emit(CarError(e.toString()));
    }
  }

  Future<List<String>> getVehicleTypes() async {
    try {
      print('🔄 [CarCubit] Fetching vehicle types');
      final types = await _firestore.getVehicleTypes();
      print('✅ [CarCubit] Vehicle types fetched: ${types.length} types');
      return types;
    } catch (e, stackTrace) {
      print('❌ [CarCubit] Error fetching vehicle types: $e');
      print('📍 Stack trace: $stackTrace');
      emit(CarError(e.toString()));
      return [];
    }
  }
}

