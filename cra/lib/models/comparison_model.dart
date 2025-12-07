import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

class ComparisonModel extends Equatable {
  final String comparisonId;
  final String userId;
  final List<String> carIds; // 2-3 car IDs
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String? name; // Optional name for saved comparison

  const ComparisonModel({
    required this.comparisonId,
    required this.userId,
    required this.carIds,
    required this.createdAt,
    this.updatedAt,
    this.name,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'carIds': carIds,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
      'name': name,
    };
  }

  factory ComparisonModel.fromDoc(String id, Map<String, dynamic> data) {
    return ComparisonModel(
      comparisonId: id,
      userId: data['userId'] ?? '',
      carIds: List<String>.from(data['carIds'] ?? []),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
      name: data['name'] as String?,
    );
  }

  ComparisonModel copyWith({
    String? comparisonId,
    String? userId,
    List<String>? carIds,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? name,
  }) {
    return ComparisonModel(
      comparisonId: comparisonId ?? this.comparisonId,
      userId: userId ?? this.userId,
      carIds: carIds ?? this.carIds,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      name: name ?? this.name,
    );
  }

  @override
  List<Object?> get props => [
        comparisonId,
        userId,
        carIds,
        createdAt,
        updatedAt,
        name,
      ];
}

