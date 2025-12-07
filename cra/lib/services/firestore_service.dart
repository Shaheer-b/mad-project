import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/booking_model.dart';
import '../models/car_model.dart';
import '../models/chat_message.dart';
import '../models/chat_summary.dart';
import '../models/comparison_model.dart';
import '../models/review_model.dart';
import '../models/user_model.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Collections
  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection('users');
  CollectionReference<Map<String, dynamic>> get _cars =>
      _db.collection('cars');
  CollectionReference<Map<String, dynamic>> get _bookings =>
      _db.collection('bookings');
  CollectionReference<Map<String, dynamic>> get _reviews =>
      _db.collection('reviews');
  CollectionReference<Map<String, dynamic>> get _comparisons =>
      _db.collection('comparisons');
  CollectionReference<Map<String, dynamic>> get _chats =>
      _db.collection('chats');
  CollectionReference<Map<String, dynamic>> _chatMessages(String userId) =>
      _chats.doc(userId).collection('messages');

  // Helper method to handle Firestore index errors
  void _handleIndexError(dynamic error, String operation) {
    if (error is FirebaseException) {
      if (error.code == 'failed-precondition' || 
          error.message?.contains('index') == true ||
          error.message?.contains('The query requires an index') == true) {
        print('');
        print('⚠️⚠️⚠️ FIRESTORE INDEX ERROR DETECTED ⚠️⚠️⚠️');
        print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
        print('❌ [FirestoreService] Index required for operation: $operation');
        print('📍 Error Code: ${error.code}');
        print('📍 Error Message: ${error.message}');
        print('');
        print('📋 TO FIX THIS:');
        print('1. Check the error message above for the index creation URL');
        print('2. Or go to Firebase Console → Firestore → Indexes');
        print('3. Create the required composite index manually');
        print('');
        
        // Try to extract the index creation URL from the error message
        final errorMsg = error.message ?? '';
        final urlMatch = RegExp(r'https://console\.firebase\.google\.com[^\s]+').firstMatch(errorMsg);
        if (urlMatch != null) {
          print('🔗 INDEX CREATION URL:');
          print('   ${urlMatch.group(0)}');
          print('');
        }
        
        print('💡 TIP: Copy the URL above and open it in your browser to create the index automatically');
        print('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
        print('');
      } else {
        print('❌ [FirestoreService] Firestore error in $operation: ${error.code} - ${error.message}');
      }
    } else {
      print('❌ [FirestoreService] Error in $operation: $error');
    }
  }

  // ========== USER OPERATIONS ==========

  Future<void> ensureUserDocument(User user, {
    String? fullName,
    String? phoneNumber,
    String? profilePicture,
  }) async {
    try {
      print('🔄 [FirestoreService] Ensuring user document exists: ${user.uid}');
      final doc = _users.doc(user.uid);
      final snapshot = await doc.get();
      if (!snapshot.exists) {
        await doc.set({
          'email': user.email,
          'fullName': fullName ?? '',
          'phoneNumber': phoneNumber ?? '',
          'profilePicture': profilePicture ?? '',
          'createdAt': FieldValue.serverTimestamp(),
          'isAdmin': false,
        });
        print('✅ [FirestoreService] User document created: ${user.uid}');
      } else {
        print('ℹ️ [FirestoreService] User document already exists: ${user.uid}');
      }
    } catch (e, stackTrace) {
      print('❌ [FirestoreService] Error ensuring user document: $e');
      print('📍 Stack trace: $stackTrace');
      rethrow;
    }
  }

  Future<UserModel?> getUser(String userId) async {
    try {
      print('🔄 [FirestoreService] Fetching user: $userId');
      final doc = await _users.doc(userId).get();
      if (!doc.exists) {
        print('⚠️ [FirestoreService] User not found: $userId');
        return null;
      }
      final user = UserModel.fromDoc(doc.id, doc.data()!);
      print('✅ [FirestoreService] User fetched successfully: ${user.email}');
      return user;
    } catch (e, stackTrace) {
      print('❌ [FirestoreService] Error fetching user: $e');
      print('📍 Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Stream a single user by ID (for real-time updates)
  Stream<UserModel?> streamUser(String userId) {
    return _users.doc(userId).snapshots().map((doc) {
      if (!doc.exists) {
        print('⚠️ [FirestoreService] User document not found in stream: $userId');
        return null;
      }
      try {
        return UserModel.fromDoc(doc.id, doc.data()!);
      } catch (e, stackTrace) {
        print('❌ [FirestoreService] Error parsing user document: $e');
        print('📍 Stack trace: $stackTrace');
        return null;
      }
    }).handleError((error) {
      print('❌ [FirestoreService] Error in streamUser: $error');
      return null;
    });
  }

  Future<Map<String, dynamic>?> getUserProfile(String userId) async {
    final doc = await _users.doc(userId).get();
    return doc.data();
  }

  Future<void> updateUserProfile(
    String userId, {
    String? fullName,
    String? phoneNumber,
    String? profilePicture,
    DriverLicense? driverLicense,
  }) async {
    final updateData = <String, dynamic>{};
    if (fullName != null) updateData['fullName'] = fullName;
    if (phoneNumber != null) updateData['phoneNumber'] = phoneNumber;
    if (profilePicture != null) updateData['profilePicture'] = profilePicture;
    if (driverLicense != null) updateData['driverLicense'] = driverLicense.toMap();

    await _users.doc(userId).update(updateData);
  }

  /// Update driver verification status
  Future<void> updateVerificationStatus(
    String userId, {
    required String status, // 'not_verified', 'verified', 'failed', 'pending'
    String? failureReason,
  }) async {
    try {
      final updateData = <String, dynamic>{
        'verificationStatus': status,
      };
      
      if (failureReason != null) {
        updateData['verificationFailureReason'] = failureReason;
      }
      
      if (status == 'verified') {
        updateData['verificationDate'] = FieldValue.serverTimestamp();
      }
      
      await _users.doc(userId).update(updateData);
      print('✅ [FirestoreService] Verification status updated: $status');
    } catch (e) {
      print('❌ [FirestoreService] Error updating verification status: $e');
      rethrow;
    }
  }

  /// Reset verification status for re-KYC
  Future<void> resetVerification(String userId) async {
    try {
      await _users.doc(userId).update({
        'verificationStatus': 'not_verified',
        'verificationFailureReason': null,
        'verificationDate': null,
      });
      print('✅ [FirestoreService] Verification reset for re-KYC');
    } catch (e) {
      print('❌ [FirestoreService] Error resetting verification: $e');
      rethrow;
    }
  }

  Future<bool> isAdmin(String userId) async {
    final doc = await _users.doc(userId).get();
    return (doc.data()?['isAdmin'] ?? false) as bool;
  }

  Stream<List<UserModel>> streamAllUsers() {
    return _users.snapshots().map(
          (snap) => snap.docs
              .map((d) => UserModel.fromDoc(d.id, d.data()))
              .toList(growable: false),
        )
        .handleError((error) {
          _handleIndexError(error, 'streamAllUsers');
          return <UserModel>[];
        });
  }

  Future<void> disableUser(String userId) async {
    try {
      print('🔄 [FirestoreService] Disabling user: $userId');
      await _users.doc(userId).update({'disabled': true, 'disabledAt': FieldValue.serverTimestamp()});
      print('✅ [FirestoreService] User disabled successfully');
    } catch (e, stackTrace) {
      print('❌ [FirestoreService] Error disabling user: $e');
      print('📍 Stack trace: $stackTrace');
      rethrow;
    }
  }

  Future<void> enableUser(String userId) async {
    try {
      print('🔄 [FirestoreService] Enabling user: $userId');
      await _users.doc(userId).update({'disabled': false});
      print('✅ [FirestoreService] User enabled successfully');
    } catch (e, stackTrace) {
      print('❌ [FirestoreService] Error enabling user: $e');
      print('📍 Stack trace: $stackTrace');
      rethrow;
    }
  }

  Future<void> deleteUser(String userId) async {
    try {
      print('🔄 [FirestoreService] Deleting user: $userId');
      // Delete user document
      await _users.doc(userId).delete();
      print('✅ [FirestoreService] User document deleted successfully');
      
      // Note: Firebase Auth user deletion should be done separately if needed
      // This only deletes the Firestore document
    } catch (e, stackTrace) {
      print('❌ [FirestoreService] Error deleting user: $e');
      print('📍 Stack trace: $stackTrace');
      rethrow;
    }
  }

  // ========== CAR OPERATIONS ==========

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
    Query<Map<String, dynamic>> query = _cars;

    if (availableOnly == true) {
      query = query.where('isAvailable', isEqualTo: true);
    }
    if (vehicleType != null && vehicleType.isNotEmpty) {
      query = query.where('vehicleType', isEqualTo: vehicleType);
    }
    if (fuelType != null && fuelType.isNotEmpty) {
      query = query.where('fuelType', isEqualTo: fuelType);
    }
    if (transmission != null && transmission.isNotEmpty) {
      query = query.where('transmission', isEqualTo: transmission);
    }
    if (minSeats != null) {
      query = query.where('seats', isGreaterThanOrEqualTo: minSeats);
    }
    if (minPrice != null) {
      query = query.where('pricePerDay', isGreaterThanOrEqualTo: minPrice);
    }
    if (maxPrice != null) {
      query = query.where('pricePerDay', isLessThanOrEqualTo: maxPrice);
    }

    query = query.orderBy('pricePerDay');

    return query.snapshots().map(
          (snap) {
            var cars = snap.docs
                .map((d) => CarModel.fromDoc(d.id, d.data()))
                .toList(growable: false);

            // Client-side search filtering
            if (searchQuery != null && searchQuery.isNotEmpty) {
              final query = searchQuery.toLowerCase();
              cars = cars.where((car) {
                return car.brand.toLowerCase().contains(query) ||
                    car.model.toLowerCase().contains(query) ||
                    car.name.toLowerCase().contains(query);
              }).toList();
            }

            return cars;
          },
        ).handleError((error) {
          _handleIndexError(error, 'streamCars');
          // Return empty list on error to prevent app crash
          return <CarModel>[];
        });
  }

  Future<CarModel?> getCarById(String carId) async {
    final doc = await _cars.doc(carId).get();
    if (!doc.exists) return null;
    return CarModel.fromDoc(doc.id, doc.data()!);
  }

  /// Stream a single car by ID (for real-time updates)
  Stream<CarModel?> streamCarById(String carId) {
    return _cars.doc(carId).snapshots().map((doc) {
      if (!doc.exists) {
        print('⚠️ [FirestoreService] Car document not found: $carId');
        return null;
      }
      try {
        return CarModel.fromDoc(doc.id, doc.data()!);
      } catch (e, stackTrace) {
        print('❌ [FirestoreService] Error parsing car document: $e');
        print('📍 Stack trace: $stackTrace');
        return null;
      }
    }).handleError((error) {
      print('❌ [FirestoreService] Error in streamCarById: $error');
      return null;
    });
  }

  Future<void> addOrUpdateCar(CarModel car) async {
    if (car.carId.isEmpty) {
      await _cars.add(car.toMap());
    } else {
      await _cars.doc(car.carId).set(car.toMap(), SetOptions(merge: true));
    }
  }

  Future<void> deleteCar(String carId) async {
    await _cars.doc(carId).delete();
  }

  Future<void> setCarAvailability(String carId, bool available) async {
    await _cars.doc(carId).update({'isAvailable': available});
  }

  Future<List<String>> getVehicleTypes() async {
    final snap = await _cars.get();
    final types = <String>{};
    for (var doc in snap.docs) {
      final data = doc.data();
      if (data['vehicleType'] != null) {
        types.add(data['vehicleType'] as String);
      }
    }
    return types.toList()..sort();
  }

  // ========== BOOKING OPERATIONS ==========

  Stream<List<BookingModel>> streamUserBookings(String userId) {
    return _bookings
        .where('userId', isEqualTo: userId)
        .orderBy('pickupDate', descending: true)
        .snapshots()
        .map(
          (snap) {
            final bookings = snap.docs
                .map((d) => BookingModel.fromDoc(d.id, d.data()))
                .toList(growable: false);
            // Auto-complete expired bookings
            _autoCompleteExpiredBookings(bookings);
            return bookings;
          },
        )
        .handleError((error) {
          _handleIndexError(error, 'streamUserBookings');
          // Return empty list on error to prevent app crash
          return <BookingModel>[];
        });
  }

  Stream<List<BookingModel>> streamAllBookings() {
    return _bookings
        .orderBy('pickupDate', descending: true)
        .snapshots()
        .map(
          (snap) {
            final bookings = snap.docs
                .map((d) => BookingModel.fromDoc(d.id, d.data()))
                .toList(growable: false);
            // Auto-complete expired bookings
            _autoCompleteExpiredBookings(bookings);
            return bookings;
          },
        )
        .handleError((error) {
          _handleIndexError(error, 'streamAllBookings');
          // Return empty list on error to prevent app crash
          return <BookingModel>[];
        });
  }

  /// Automatically complete bookings where dropoff date has passed
  Future<void> _autoCompleteExpiredBookings(List<BookingModel> bookings) async {
    try {
      final now = DateTime.now();
      final expiredBookings = bookings.where((booking) {
        final isExpired = booking.dropoffDate.isBefore(now);
        final isActive = booking.bookingStatus != 'completed' && 
                        booking.bookingStatus != 'cancelled';
        return isExpired && isActive;
      }).toList();

      if (expiredBookings.isEmpty) {
        return;
      }

      print('🔄 [FirestoreService] Auto-completing ${expiredBookings.length} expired booking(s)');
      
      for (final booking in expiredBookings) {
        try {
          await updateBookingStatus(booking.bookingId, 'completed');
          print('✅ [FirestoreService] Auto-completed booking: ${booking.bookingId}');
        } catch (e) {
          print('❌ [FirestoreService] Error auto-completing booking ${booking.bookingId}: $e');
        }
      }
    } catch (e, stackTrace) {
      print('❌ [FirestoreService] Error in auto-complete expired bookings: $e');
      print('📍 Stack trace: $stackTrace');
    }
  }

  /// Check if a car has any active bookings (pending, confirmed, or active)
  Future<bool> hasActiveBookings(String carId) async {
    try {
      print('🔄 [FirestoreService] Checking active bookings for car: $carId');
      // Use whereIn to check for multiple statuses in a single query
      final activeStatuses = ['pending', 'confirmed', 'active'];
      final activeBookings = await _bookings
          .where('carId', isEqualTo: carId)
          .where('bookingStatus', whereIn: activeStatuses)
          .get();
      
      final hasActive = activeBookings.docs.isNotEmpty;
      print('📊 [FirestoreService] Car $carId has active bookings: $hasActive');
      if (hasActive) {
        print('   - Active bookings count: ${activeBookings.docs.length}');
        // Log breakdown by status
        final statusCounts = <String, int>{};
        for (var doc in activeBookings.docs) {
          final status = doc.data()['bookingStatus'] as String? ?? 'unknown';
          statusCounts[status] = (statusCounts[status] ?? 0) + 1;
        }
        statusCounts.forEach((status, count) {
          print('     - $status: $count');
        });
      }
      return hasActive;
    } catch (e, stackTrace) {
      print('❌ [FirestoreService] Error checking active bookings: $e');
      print('📍 Stack trace: $stackTrace');
      // If there's an error (e.g., missing index), assume there might be active bookings for safety
      return true;
    }
  }

  /// Update car availability based on active bookings
  Future<void> _updateCarAvailabilityFromBookings(String carId) async {
    try {
      print('🔄 [FirestoreService] Updating car availability from bookings: $carId');
      final hasActive = await hasActiveBookings(carId);
      await setCarAvailability(carId, !hasActive);
      print('✅ [FirestoreService] Car availability set to: ${!hasActive}');
    } catch (e, stackTrace) {
      print('❌ [FirestoreService] Error updating car availability: $e');
      print('📍 Stack trace: $stackTrace');
    }
  }

  Future<void> createBooking(BookingModel booking) async {
    try {
      print('🔄 [FirestoreService] Creating booking for car: ${booking.carId}');
      
      // Check if car already has active bookings
      final hasActive = await hasActiveBookings(booking.carId);
      if (hasActive) {
        print('⚠️ [FirestoreService] Car ${booking.carId} already has active bookings');
        throw Exception('This car is already booked. Please select another car.');
      }
      
      // Check if car is available
      final car = await getCarById(booking.carId);
      if (car == null) {
        throw Exception('Car not found');
      }
      if (!car.isAvailable) {
        print('⚠️ [FirestoreService] Car ${booking.carId} is not available');
        throw Exception('This car is not available for booking.');
      }
      
      await _bookings.add(booking.toMap());
      print('✅ [FirestoreService] Booking created successfully');
      // Mark car as unavailable
      await setCarAvailability(booking.carId, false);
      print('✅ [FirestoreService] Car availability updated to false');
      
      // Notify all admins about new booking request
      await _notifyAdminsAboutBooking(booking);
    } catch (e, stackTrace) {
      print('❌ [FirestoreService] Error creating booking: $e');
      print('📍 Stack trace: $stackTrace');
      rethrow;
    }
  }

  Future<void> updateBookingStatus(String bookingId, String status) async {
    try {
      print('🔄 [FirestoreService] Updating booking status: $bookingId -> $status');
      final bookingDoc = await _bookings.doc(bookingId).get();
      if (!bookingDoc.exists) {
        print('⚠️ [FirestoreService] Booking not found: $bookingId');
        return;
      }

      final booking = BookingModel.fromDoc(bookingId, bookingDoc.data()!);
      final previousStatus = booking.bookingStatus;
      
      // Only update if status actually changed
      if (previousStatus == status) {
        print('ℹ️ [FirestoreService] Status unchanged ($status), skipping update');
        return;
      }
      
      await _bookings.doc(bookingId).update({'bookingStatus': status});
      print('✅ [FirestoreService] Booking status updated from $previousStatus to $status');

      // Update car availability based on active bookings
      // If status is pending, confirmed, or active, car should be unavailable
      // If status is cancelled or completed, check if there are other active bookings
      if (status == 'pending' || status == 'confirmed' || status == 'active') {
        await setCarAvailability(booking.carId, false);
        print('✅ [FirestoreService] Car availability set to false (status: $status)');
      } else if (status == 'cancelled' || status == 'completed') {
        // Check if there are other active bookings for this car
        await _updateCarAvailabilityFromBookings(booking.carId);
      }

      // Create notification for user (only once per status change)
        await _createNotification(
          booking.userId,
          'Booking Status Updated',
          'Your booking for ${booking.carId} is now $status',
          type: 'booking',
          targetId: booking.bookingId,
        );
      print('✅ [FirestoreService] Notification created for user');
    } catch (e, stackTrace) {
      print('❌ [FirestoreService] Error updating booking status: $e');
      print('📍 Stack trace: $stackTrace');
      rethrow;
    }
  }

  Future<void> updatePaymentStatus(String bookingId, String paymentStatus) async {
    try {
      print('🔄 [FirestoreService] Updating payment status: $bookingId -> $paymentStatus');
      await _bookings.doc(bookingId).update({'paymentStatus': paymentStatus});
      print('✅ [FirestoreService] Payment status updated successfully');
    } catch (e, stackTrace) {
      print('❌ [FirestoreService] Error updating payment status: $e');
      print('📍 Stack trace: $stackTrace');
      rethrow;
    }
  }

  Future<BookingModel?> getBookingById(String bookingId) async {
    try {
      print('🔄 [FirestoreService] Fetching booking: $bookingId');
      final doc = await _bookings.doc(bookingId).get();
      if (!doc.exists) {
        print('⚠️ [FirestoreService] Booking not found: $bookingId');
        return null;
      }
      final booking = BookingModel.fromDoc(doc.id, doc.data()!);
      print('✅ [FirestoreService] Booking fetched successfully');
      return booking;
    } catch (e, stackTrace) {
      print('❌ [FirestoreService] Error fetching booking: $e');
      print('📍 Stack trace: $stackTrace');
      rethrow;
    }
  }

  // ========== REVIEW OPERATIONS ==========

  Stream<List<ReviewModel>> streamCarReviews(String carId, {int limit = 20}) {
    return _reviews
        .where('carId', isEqualTo: carId)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => ReviewModel.fromDoc(d.id, d.data()))
              .toList(growable: false),
        )
        .handleError((error) {
          _handleIndexError(error, 'streamCarReviews');
          // Return empty list on error to prevent app crash
          return <ReviewModel>[];
        });
  }

  Future<void> addReview(ReviewModel review) async {
    try {
      print('🔄 [FirestoreService] Adding review for car: ${review.carId}');
      final reviewData = review.toMap();
      // Include userName if available
      if (review.userName != null) {
        reviewData['userName'] = review.userName;
      }
      await _reviews.add(reviewData);
      print('✅ [FirestoreService] Review added successfully');
      // Update car rating
      await _updateCarRating(review.carId);
    } catch (e, stackTrace) {
      print('❌ [FirestoreService] Error adding review: $e');
      print('📍 Stack trace: $stackTrace');
      rethrow;
    }
  }

  Future<void> _updateCarRating(String carId) async {
    try {
      print('🔄 [FirestoreService] Updating car rating: $carId');
      final reviewsSnap = await _reviews.where('carId', isEqualTo: carId).get();
      if (reviewsSnap.docs.isEmpty) {
        print('ℹ️ [FirestoreService] No reviews found for car: $carId');
        return;
      }

      double totalRating = 0;
      for (var doc in reviewsSnap.docs) {
        totalRating += (doc.data()['rating'] ?? 0) as int;
      }
      final avgRating = totalRating / reviewsSnap.docs.length;

      await _cars.doc(carId).update({
        'rating': avgRating,
        'reviewCount': reviewsSnap.docs.length,
      });
      print('✅ [FirestoreService] Car rating updated: $avgRating (${reviewsSnap.docs.length} reviews)');
    } catch (e, stackTrace) {
      print('❌ [FirestoreService] Error updating car rating: $e');
      print('📍 Stack trace: $stackTrace');
      rethrow;
    }
  }

  Stream<List<ReviewModel>> streamAllReviews() {
    return _reviews
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => ReviewModel.fromDoc(d.id, d.data()))
              .toList(growable: false),
        )
        .handleError((error) {
          _handleIndexError(error, 'streamAllReviews');
          return <ReviewModel>[];
        });
  }

  Future<void> deleteReview(String reviewId, String carId) async {
    try {
      print('🔄 [FirestoreService] Deleting review: $reviewId');
      await _reviews.doc(reviewId).delete();
      // Update car rating after deletion
      await _updateCarRating(carId);
      print('✅ [FirestoreService] Review deleted successfully');
    } catch (e, stackTrace) {
      print('❌ [FirestoreService] Error deleting review: $e');
      print('📍 Stack trace: $stackTrace');
      rethrow;
    }
  }

  // ========== COMPARISON OPERATIONS ==========

  Stream<List<ComparisonModel>> streamUserComparisons(String userId) {
    return _comparisons
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) {
            final comparisons = snap.docs
                .map((d) => ComparisonModel.fromDoc(d.id, d.data()))
                .toList();
            // Sort by updatedAt if available, otherwise by createdAt
            comparisons.sort((a, b) {
              final aDate = a.updatedAt ?? a.createdAt;
              final bDate = b.updatedAt ?? b.createdAt;
              return bDate.compareTo(aDate);
            });
            return comparisons;
          },
        )
        .handleError((error) {
          _handleIndexError(error, 'streamUserComparisons');
          return <ComparisonModel>[];
        });
  }

  Future<String> saveComparison(ComparisonModel comparison) async {
    try {
      print('🔄 [FirestoreService] Saving comparison: ${comparison.comparisonId}');
      if (comparison.comparisonId.isEmpty) {
        // New comparison
        final docRef = await _comparisons.add(comparison.toMap());
        print('✅ [FirestoreService] Comparison saved with ID: ${docRef.id}');
        return docRef.id;
      } else {
        // Update existing
        await _comparisons.doc(comparison.comparisonId).update({
          ...comparison.toMap(),
          'updatedAt': Timestamp.fromDate(DateTime.now()),
        });
        print('✅ [FirestoreService] Comparison updated: ${comparison.comparisonId}');
        return comparison.comparisonId;
      }
    } catch (e, stackTrace) {
      print('❌ [FirestoreService] Error saving comparison: $e');
      print('📍 Stack trace: $stackTrace');
      rethrow;
    }
  }

  Future<void> deleteComparison(String comparisonId) async {
    try {
      print('🔄 [FirestoreService] Deleting comparison: $comparisonId');
      await _comparisons.doc(comparisonId).delete();
      print('✅ [FirestoreService] Comparison deleted successfully');
    } catch (e, stackTrace) {
      print('❌ [FirestoreService] Error deleting comparison: $e');
      print('📍 Stack trace: $stackTrace');
      rethrow;
    }
  }

  Future<ComparisonModel?> getComparison(String comparisonId) async {
    try {
      print('🔄 [FirestoreService] Fetching comparison: $comparisonId');
      final doc = await _comparisons.doc(comparisonId).get();
      if (!doc.exists) {
        print('ℹ️ [FirestoreService] Comparison not found: $comparisonId');
        return null;
      }
      final comparison = ComparisonModel.fromDoc(doc.id, doc.data()!);
      print('✅ [FirestoreService] Comparison fetched successfully');
      return comparison;
    } catch (e, stackTrace) {
      print('❌ [FirestoreService] Error fetching comparison: $e');
      print('📍 Stack trace: $stackTrace');
      rethrow;
    }
  }

  // ========== CHAT OPERATIONS ==========

  Stream<List<ChatMessage>> streamChatMessages(String userId) {
    return _chatMessages(userId)
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => ChatMessage.fromDoc(d.id, d.data()))
              .toList(growable: false),
        )
        .handleError((error) {
          _handleIndexError(error, 'streamChatMessages');
          return <ChatMessage>[];
        });
  }

  Stream<List<ChatSummary>> streamChatSummaries() {
    return _chats
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => ChatSummary.fromDoc(d.id, d.data()))
              .toList(growable: false),
        )
        .handleError((error) {
          _handleIndexError(error, 'streamChatSummaries');
          return <ChatSummary>[];
        });
  }

  Future<void> sendChatMessage({
    required String userId,
    required String senderId,
    required String senderName,
    required bool senderIsAdmin,
    required String message,
    required String userName,
    required String userEmail,
  }) async {
    try {
      print('🔄 [FirestoreService] Sending chat message for user: $userId');
      final messagesRef = _chatMessages(userId);
      final summaryRef = _chats.doc(userId);

      await messagesRef.add({
        'userId': userId,
        'senderId': senderId,
        'senderName': senderName,
        'message': message,
        'isAdminSender': senderIsAdmin,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Get current summary to preserve unread counts
      final currentSummary = await summaryRef.get();
      final currentData = currentSummary.data();

      final summaryData = <String, dynamic>{
        'userId': userId,
        'userName': userName,
        'userEmail': userEmail,
        'lastMessage': message,
        'lastSenderIsAdmin': senderIsAdmin,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      // Handle unread counts properly
      if (senderIsAdmin) {
        // Admin sent message - reset admin unread, increment user unread
        summaryData['unreadAdminCount'] = 0;
        final currentUserUnread = (currentData?['unreadUserCount'] as num?)?.toInt() ?? 0;
        summaryData['unreadUserCount'] = currentUserUnread + 1;
      } else {
        // User sent message - increment admin unread, reset user unread
        final currentAdminUnread = (currentData?['unreadAdminCount'] as num?)?.toInt() ?? 0;
        summaryData['unreadAdminCount'] = currentAdminUnread + 1;
        summaryData['unreadUserCount'] = 0;
      }

      await summaryRef.set(summaryData, SetOptions(merge: true));

      if (senderIsAdmin) {
        await markUserMessagesAsRead(userId);
        await _createNotification(
          userId,
          'Support reply',
          'An admin replied to your support chat',
          type: 'chat',
          targetId: userId,
        );
      } else {
        await _notifyAdminsAboutChat(userId, userName, message);
      }

      print('✅ [FirestoreService] Chat message sent');
    } catch (e, stackTrace) {
      print('❌ [FirestoreService] Error sending chat message: $e');
      print('📍 Stack trace: $stackTrace');
      rethrow;
    }
  }

  Future<void> markAdminMessagesAsRead(String userId) async {
    try {
      print('🔄 [FirestoreService] Marking admin messages as read for $userId');
      final unread = await _chatMessages(userId)
          .where('isAdminSender', isEqualTo: true)
          .where('read', isEqualTo: false)
          .get();
      if (unread.docs.isEmpty) return;

      final batch = _db.batch();
      for (final doc in unread.docs) {
        batch.update(doc.reference, {'read': true});
      }
      batch.set(
        _chats.doc(userId),
        {'unreadUserCount': 0},
        SetOptions(merge: true),
      );
      await batch.commit();
      print('✅ [FirestoreService] Admin messages marked as read');
    } catch (e, stackTrace) {
      print('❌ [FirestoreService] Error marking admin messages as read: $e');
      print('📍 Stack trace: $stackTrace');
    }
  }

  Future<void> markUserMessagesAsRead(String userId) async {
    try {
      print('🔄 [FirestoreService] Marking user messages as read for $userId');
      final unread = await _chatMessages(userId)
          .where('isAdminSender', isEqualTo: false)
          .where('read', isEqualTo: false)
          .get();
      if (unread.docs.isEmpty) return;

      final batch = _db.batch();
      for (final doc in unread.docs) {
        batch.update(doc.reference, {'read': true});
      }
      batch.set(
        _chats.doc(userId),
        {'unreadAdminCount': 0},
        SetOptions(merge: true),
      );
      await batch.commit();
      print('✅ [FirestoreService] User messages marked as read');
    } catch (e, stackTrace) {
      print('❌ [FirestoreService] Error marking user messages as read: $e');
      print('📍 Stack trace: $stackTrace');
    }
  }

  // ========== NOTIFICATION OPERATIONS ==========

  Future<void> _createNotification(
    String userId,
    String title,
    String body, {
    String? type,
    String? targetId,
  }) async {
    try {
      print('🔄 [FirestoreService] Creating notification for user: $userId');
      final notificationData = {
        'userId': userId,
        'title': title,
        'body': body,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      };
      
      if (type != null) {
        notificationData['type'] = type;
      }
      if (targetId != null) {
        notificationData['targetId'] = targetId;
      }
      
      await _db.collection('notifications').add(notificationData);
      print('✅ [FirestoreService] Notification created successfully');
    } catch (e, stackTrace) {
      print('❌ [FirestoreService] Error creating notification: $e');
      print('📍 Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Notify all admins about a new booking request
  Future<void> _notifyAdminsAboutBooking(BookingModel booking) async {
    try {
      print('🔄 [FirestoreService] Notifying admins about new booking request');
      // Get all admin users
      final adminUsers = await _users.where('isAdmin', isEqualTo: true).get();
      print('📊 [FirestoreService] Found ${adminUsers.docs.length} admin(s)');
      
      // Get car details for notification
      final car = await getCarById(booking.carId);
      final carName = car != null ? car.name : 'Car ${booking.carId.substring(0, 8)}';
      
      // Send notification to each admin
      for (var adminDoc in adminUsers.docs) {
        final adminId = adminDoc.id;
        await _createNotification(
          adminId,
          'New Booking Request',
          'A new booking request has been received for $carName',
          type: 'booking',
          targetId: booking.bookingId,
        );
        print('✅ [FirestoreService] Notification sent to admin: $adminId');
      }
      print('✅ [FirestoreService] All admins notified about booking request');
    } catch (e, stackTrace) {
      print('❌ [FirestoreService] Error notifying admins: $e');
      print('📍 Stack trace: $stackTrace');
      // Don't rethrow - notification failure shouldn't break booking creation
    }
  }

  Future<void> _notifyAdminsAboutChat(
    String userId,
    String userName,
    String message,
  ) async {
    try {
      print('🔄 [FirestoreService] Notifying admins about new chat message from $userName');
      final admins = await _users.where('isAdmin', isEqualTo: true).get();
      print('📊 [FirestoreService] Found ${admins.docs.length} admin(s) to notify');
      
      if (admins.docs.isEmpty) {
        print('⚠️ [FirestoreService] No admins found in database');
        return;
      }

      for (final admin in admins.docs) {
        print('📤 [FirestoreService] Creating notification for admin: ${admin.id}');
        await _createNotification(
          admin.id,
          'New support message',
          '$userName: ${message.length > 60 ? message.substring(0, 60) + '...' : message}',
          type: 'chat',
          targetId: userId,
        );
        print('✅ [FirestoreService] Notification created for admin: ${admin.id}');
      }
      print('✅ [FirestoreService] All admins notified about chat message');
    } catch (e, stackTrace) {
      print('❌ [FirestoreService] Error notifying admins about chat: $e');
      print('📍 Stack trace: $stackTrace');
      rethrow; // Re-throw to see the error in the calling function
    }
  }

  Stream<List<Map<String, dynamic>>> streamNotifications(String userId) {
    return _db
        .collection('notifications')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs.map((d) => {
                'id': d.id,
                ...d.data(),
              }).toList(growable: false),
        )
        .handleError((error) {
          _handleIndexError(error, 'streamNotifications');
          // Return empty list on error to prevent app crash
          return <Map<String, dynamic>>[];
        });
  }

  Future<void> markNotificationAsRead(String notificationId) async {
    try {
      print('🔄 [FirestoreService] Marking notification as read: $notificationId');
      await _db.collection('notifications').doc(notificationId).update({'read': true});
      print('✅ [FirestoreService] Notification marked as read successfully');
    } catch (e, stackTrace) {
      print('❌ [FirestoreService] Error marking notification as read: $e');
      print('📍 Stack trace: $stackTrace');
      rethrow;
    }
  }

  // ========== DASHBOARD METRICS ==========

  Future<Map<String, dynamic>> getDashboardMetrics() async {
    try {
      print('🔄 [FirestoreService] Fetching dashboard metrics');
      final carsSnap = await _cars.get();
      final bookingsSnap = await _bookings.get();
      final usersSnap = await _users.get();

      int totalBookings = bookingsSnap.docs.length;
      double totalRevenue = 0;
      int availableCars = 0;
      int totalCars = carsSnap.docs.length;

      for (var doc in carsSnap.docs) {
        if (doc.data()['isAvailable'] == true) availableCars++;
      }

      for (var doc in bookingsSnap.docs) {
        final data = doc.data();
        if (data['paymentStatus'] == 'paid') {
          totalRevenue += (data['totalAmount'] ?? 0).toDouble();
        }
      }

      final metrics = {
        'totalBookings': totalBookings,
        'totalRevenue': totalRevenue,
        'availableCars': availableCars,
        'totalCars': totalCars,
        'totalUsers': usersSnap.docs.length,
      };
      print('✅ [FirestoreService] Dashboard metrics fetched: $metrics');
      return metrics;
    } catch (e, stackTrace) {
      print('❌ [FirestoreService] Error fetching dashboard metrics: $e');
      print('📍 Stack trace: $stackTrace');
      rethrow;
    }
  }

  // ========== WISHLIST OPERATIONS ==========

  Future<void> addToWishlist(String userId, String carId) async {
    try {
      print('🔄 [FirestoreService] Adding car $carId to wishlist for user $userId');
      // Use FieldValue.arrayUnion for atomic update - this is more efficient and thread-safe
      await _users.doc(userId).update({
        'wishlist': FieldValue.arrayUnion([carId]),
      });
      print('✅ [FirestoreService] Car added to wishlist successfully');
    } catch (e, stackTrace) {
      print('❌ [FirestoreService] Error adding to wishlist: $e');
      print('📍 Stack trace: $stackTrace');
      rethrow;
    }
  }

  Future<void> removeFromWishlist(String userId, String carId) async {
    try {
      print('🔄 [FirestoreService] Removing car $carId from wishlist for user $userId');
      // Use FieldValue.arrayRemove for atomic update - this is more efficient and thread-safe
      await _users.doc(userId).update({
        'wishlist': FieldValue.arrayRemove([carId]),
      });
      print('✅ [FirestoreService] Car removed from wishlist successfully');
    } catch (e, stackTrace) {
      print('❌ [FirestoreService] Error removing from wishlist: $e');
      print('📍 Stack trace: $stackTrace');
      rethrow;
    }
  }

  Future<bool> isInWishlist(String userId, String carId) async {
    try {
      final user = await getUser(userId);
      if (user == null) return false;
      return user.wishlist.contains(carId);
    } catch (e) {
      print('❌ [FirestoreService] Error checking wishlist: $e');
      return false;
    }
  }

  /// Stream to check if a car is in wishlist (reactive)
  Stream<bool> isInWishlistStream(String userId, String carId) {
    return _users.doc(userId).snapshots().map((userDoc) {
      if (!userDoc.exists) {
        return false;
      }
      final userData = userDoc.data();
      if (userData == null) return false;
      final wishlist = (userData['wishlist'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [];
      return wishlist.contains(carId);
    }).handleError((error) {
      print('❌ [FirestoreService] Error in wishlist stream: $error');
      return false;
    });
  }

  Stream<List<CarModel>> streamWishlistCars(String userId) {
    return _users.doc(userId).snapshots().asyncMap((userDoc) async {
      if (!userDoc.exists) {
        print('⚠️ [FirestoreService] User document not found for wishlist');
        return <CarModel>[];
      }

      final userData = userDoc.data()!;
      final wishlist = (userData['wishlist'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [];
      
      if (wishlist.isEmpty) {
        return <CarModel>[];
      }

      // Fetch all wishlisted cars
      final cars = <CarModel>[];
      for (final carId in wishlist) {
        try {
          final car = await getCarById(carId);
          if (car != null) {
            cars.add(car);
          }
        } catch (e) {
          print('⚠️ [FirestoreService] Error fetching wishlist car $carId: $e');
        }
      }
      
      return cars;
    });
  }
}
