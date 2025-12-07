import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

class ReviewModel extends Equatable {
  final String reviewId;
  final String userId;
  final String carId;
  final String bookingId;
  final int rating; // 1-5
  final String comment;
  final DateTime createdAt;
  final String? userName; // Optional, for display

  const ReviewModel({
    required this.reviewId,
    required this.userId,
    required this.carId,
    required this.bookingId,
    required this.rating,
    required this.comment,
    required this.createdAt,
    this.userName,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'carId': carId,
      'bookingId': bookingId,
      'rating': rating,
      'comment': comment,
      'createdAt': Timestamp.fromDate(createdAt),
      if (userName != null) 'userName': userName,
    };
  }

  factory ReviewModel.fromDoc(String id, Map<String, dynamic> data) {
    return ReviewModel(
      reviewId: id,
      userId: data['userId'] ?? '',
      carId: data['carId'] ?? '',
      bookingId: data['bookingId'] ?? '',
      rating: data['rating'] ?? 0,
      comment: data['comment'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      userName: data['userName'],
    );
  }

  @override
  List<Object?> get props => [
        reviewId,
        userId,
        carId,
        bookingId,
        rating,
        comment,
        createdAt,
        userName,
      ];
}

