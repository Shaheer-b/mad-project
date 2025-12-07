import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

class UserModel extends Equatable {
  final String userId;
  final String email;
  final String fullName;
  final String phoneNumber;
  final String profilePicture; // Base64 string
  final DriverLicense? driverLicense;
  final DateTime createdAt;
  final bool isAdmin;
  final bool isDisabled;
  final List<String> wishlist; // List of carIds
  final String verificationStatus; // 'not_verified', 'verified', 'failed', 'pending'
  final String? verificationFailureReason; // Reason if verification failed
  final DateTime? verificationDate; // When verification was completed

  const UserModel({
    required this.userId,
    required this.email,
    required this.fullName,
    required this.phoneNumber,
    this.profilePicture = '',
    this.driverLicense,
    required this.createdAt,
    this.isAdmin = false,
    this.isDisabled = false,
    this.wishlist = const [],
    this.verificationStatus = 'not_verified',
    this.verificationFailureReason,
    this.verificationDate,
  });

  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'fullName': fullName,
      'phoneNumber': phoneNumber,
      'profilePicture': profilePicture,
      'driverLicense': driverLicense?.toMap(),
      'createdAt': Timestamp.fromDate(createdAt),
      'isAdmin': isAdmin,
      'disabled': isDisabled,
      'wishlist': wishlist,
      'verificationStatus': verificationStatus,
      'verificationFailureReason': verificationFailureReason,
      'verificationDate': verificationDate != null ? Timestamp.fromDate(verificationDate!) : null,
    };
  }

  factory UserModel.fromDoc(String id, Map<String, dynamic> data) {
    return UserModel(
      userId: id,
      email: data['email'] ?? '',
      fullName: data['fullName'] ?? '',
      phoneNumber: data['phoneNumber'] ?? '',
      profilePicture: data['profilePicture'] ?? '',
      driverLicense: data['driverLicense'] != null
          ? DriverLicense.fromMap(data['driverLicense'] as Map<String, dynamic>)
          : null,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isAdmin: data['isAdmin'] ?? false,
      isDisabled: data['disabled'] ?? false,
      wishlist: (data['wishlist'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      verificationStatus: data['verificationStatus'] ?? 'not_verified',
      verificationFailureReason: data['verificationFailureReason'] as String?,
      verificationDate: (data['verificationDate'] as Timestamp?)?.toDate(),
    );
  }

  UserModel copyWith({
    String? fullName,
    String? phoneNumber,
    String? profilePicture,
    DriverLicense? driverLicense,
    bool? isDisabled,
    List<String>? wishlist,
    String? verificationStatus,
    String? verificationFailureReason,
    DateTime? verificationDate,
  }) {
    return UserModel(
      userId: userId,
      email: email,
      fullName: fullName ?? this.fullName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      profilePicture: profilePicture ?? this.profilePicture,
      driverLicense: driverLicense ?? this.driverLicense,
      createdAt: createdAt,
      isAdmin: isAdmin,
      isDisabled: isDisabled ?? this.isDisabled,
      wishlist: wishlist ?? this.wishlist,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      verificationFailureReason: verificationFailureReason ?? this.verificationFailureReason,
      verificationDate: verificationDate ?? this.verificationDate,
    );
  }

  @override
  List<Object?> get props => [
        userId,
        email,
        fullName,
        phoneNumber,
        profilePicture,
        driverLicense,
        createdAt,
        isAdmin,
        isDisabled,
        wishlist,
        verificationStatus,
        verificationFailureReason,
        verificationDate,
      ];
}

class DriverLicense extends Equatable {
  final String number;
  final DateTime expiryDate;
  final String frontImage; // Base64
  final String backImage; // Base64

  const DriverLicense({
    required this.number,
    required this.expiryDate,
    required this.frontImage,
    required this.backImage,
  });

  Map<String, dynamic> toMap() {
    return {
      'number': number,
      'expiryDate': Timestamp.fromDate(expiryDate),
      'frontImage': frontImage,
      'backImage': backImage,
    };
  }

  factory DriverLicense.fromMap(Map<String, dynamic> data) {
    return DriverLicense(
      number: data['number'] ?? '',
      expiryDate: (data['expiryDate'] as Timestamp).toDate(),
      frontImage: data['frontImage'] ?? '',
      backImage: data['backImage'] ?? '',
    );
  }

  @override
  List<Object?> get props => [number, expiryDate, frontImage, backImage];
}

