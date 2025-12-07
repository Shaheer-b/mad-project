import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';

import '../../models/booking_model.dart';
import '../../services/firestore_service.dart';

part 'booking_state.dart';

class BookingCubit extends Cubit<BookingState> {
  final FirestoreService _firestore;

  BookingCubit(this._firestore) : super(BookingInitial());

  Stream<List<BookingModel>> streamUserBookings(String userId) {
    return _firestore.streamUserBookings(userId);
  }

  Stream<List<BookingModel>> streamAllBookings() {
    return _firestore.streamAllBookings();
  }

  Future<void> createBooking(BookingModel booking) async {
    emit(BookingLoading());
    try {
      print('🔄 [BookingCubit] Creating booking for car: ${booking.carId}');
      await _firestore.createBooking(booking);
      print('✅ [BookingCubit] Booking created successfully: ${booking.bookingId}');
      emit(BookingSuccess('Booking created successfully'));
    } catch (e, stackTrace) {
      print('❌ [BookingCubit] Error creating booking: $e');
      print('📍 Stack trace: $stackTrace');
      emit(BookingError(e.toString()));
    }
  }

  Future<void> updateBookingStatus(String bookingId, String status) async {
    emit(BookingLoading());
    try {
      print('🔄 [BookingCubit] Updating booking status: $bookingId -> $status');
      await _firestore.updateBookingStatus(bookingId, status);
      print('✅ [BookingCubit] Booking status updated successfully');
      emit(BookingSuccess('Booking status updated'));
    } catch (e, stackTrace) {
      print('❌ [BookingCubit] Error updating booking status: $e');
      print('📍 Stack trace: $stackTrace');
      emit(BookingError(e.toString()));
    }
  }

  Future<void> updatePaymentStatus(String bookingId, String paymentStatus) async {
    emit(BookingLoading());
    try {
      print('🔄 [BookingCubit] Updating payment status: $bookingId -> $paymentStatus');
      await _firestore.updatePaymentStatus(bookingId, paymentStatus);
      print('✅ [BookingCubit] Payment status updated successfully');
      emit(BookingSuccess('Payment status updated'));
    } catch (e, stackTrace) {
      print('❌ [BookingCubit] Error updating payment status: $e');
      print('📍 Stack trace: $stackTrace');
      emit(BookingError(e.toString()));
    }
  }

  Future<BookingModel?> getBookingById(String bookingId) async {
    try {
      print('🔄 [BookingCubit] Fetching booking: $bookingId');
      final booking = await _firestore.getBookingById(bookingId);
      if (booking != null) {
        print('✅ [BookingCubit] Booking fetched successfully');
      } else {
        print('⚠️ [BookingCubit] Booking not found: $bookingId');
      }
      return booking;
    } catch (e, stackTrace) {
      print('❌ [BookingCubit] Error fetching booking: $e');
      print('📍 Stack trace: $stackTrace');
      emit(BookingError(e.toString()));
      return null;
    }
  }
}

