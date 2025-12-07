import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

class BookingModel extends Equatable {
  final String bookingId;
  final String userId;
  final String carId;
  final String bookingStatus; // pending, confirmed, active, completed, cancelled
  final DateTime pickupDate;
  final DateTime dropoffDate;
  final String pickupLocation;
  final String dropoffLocation;
  final double totalAmount;
  final String paymentStatus; // pending, paid, failed, refunded
  final DateTime createdAt;

  const BookingModel({
    required this.bookingId,
    required this.userId,
    required this.carId,
    required this.bookingStatus,
    required this.pickupDate,
    required this.dropoffDate,
    required this.pickupLocation,
    required this.dropoffLocation,
    required this.totalAmount,
    required this.paymentStatus,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'carId': carId,
      'bookingStatus': bookingStatus,
      'pickupDate': Timestamp.fromDate(pickupDate),
      'dropoffDate': Timestamp.fromDate(dropoffDate),
      'pickupLocation': pickupLocation,
      'dropoffLocation': dropoffLocation,
      'totalAmount': totalAmount,
      'paymentStatus': paymentStatus,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory BookingModel.fromDoc(String id, Map<String, dynamic> data) {
    return BookingModel(
      bookingId: id,
      userId: data['userId'] ?? '',
      carId: data['carId'] ?? '',
      bookingStatus: data['bookingStatus'] ?? 'pending',
      pickupDate: (data['pickupDate'] as Timestamp).toDate(),
      dropoffDate: (data['dropoffDate'] as Timestamp).toDate(),
      pickupLocation: data['pickupLocation'] ?? '',
      dropoffLocation: data['dropoffLocation'] ?? '',
      totalAmount: (data['totalAmount'] ?? 0).toDouble(),
      paymentStatus: data['paymentStatus'] ?? 'pending',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  int get totalDays => dropoffDate.difference(pickupDate).inDays;

  @override
  List<Object?> get props => [
        bookingId,
        userId,
        carId,
        bookingStatus,
        pickupDate,
        dropoffDate,
        pickupLocation,
        dropoffLocation,
        totalAmount,
        paymentStatus,
        createdAt,
      ];
}

