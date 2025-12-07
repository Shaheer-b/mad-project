import 'package:cloud_firestore/cloud_firestore.dart';

class Booking {
  final String id;
  final String carId;
  final String carName;
  final String userId;
  final String userEmail;
  final DateTime startDate;
  final DateTime endDate;
  final double totalPrice;
  final String status; // pending, confirmed, cancelled, completed

  Booking({
    required this.id,
    required this.carId,
    required this.carName,
    required this.userId,
    required this.userEmail,
    required this.startDate,
    required this.endDate,
    required this.totalPrice,
    required this.status,
  });

  Map<String, dynamic> toMap() {
    return {
      'carId': carId,
      'carName': carName,
      'userId': userId,
      'userEmail': userEmail,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'totalPrice': totalPrice,
      'status': status,
    };
  }

  factory Booking.fromDoc(String id, Map<String, dynamic> data) {
    return Booking(
      id: id,
      carId: data['carId'] ?? '',
      carName: data['carName'] ?? '',
      userId: data['userId'] ?? '',
      userEmail: data['userEmail'] ?? '',
      startDate: (data['startDate'] as Timestamp).toDate(),
      endDate: (data['endDate'] as Timestamp).toDate(),
      totalPrice: (data['totalPrice'] ?? 0).toDouble(),
      status: data['status'] ?? 'pending',
    );
  }
}


