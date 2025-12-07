import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';

import '../../services/firestore_service.dart';

part 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirestoreService _firestore;

  bool _isLoadingUserData = false; // Prevent duplicate loading

  AuthCubit(this._firestore) : super(AuthInitial()) {
    _auth.authStateChanges().listen((user) {
      // Only load user data if not already loading (prevents duplicate calls)
      // This listener is mainly for handling sign out and external auth changes
      if (user != null && !_isLoadingUserData) {
        _loadUserData(user.uid);
      } else if (user == null) {
        _isLoadingUserData = false;
        emit(AuthUnauthenticated());
      }
    });
  }

  User? get currentUser => _auth.currentUser;

  Future<void> _loadUserData(String userId) async {
    if (_isLoadingUserData) {
      print('⏭️ [AuthCubit] Already loading user data, skipping duplicate call');
      return;
    }
    
    _isLoadingUserData = true;
    try {
      print('🔄 [AuthCubit] Loading user data for: $userId');
      final user = await _firestore.getUser(userId);
      final isAdmin = await _firestore.isAdmin(userId);
      if (user != null) {
        if (user.isDisabled) {
          print('⛔ [AuthCubit] User $userId is disabled. Signing out.');
          await _auth.signOut();
          emit(const AuthError('Your account has been disabled. Please contact support.'));
          _isLoadingUserData = false;
          return;
        }
        print('✅ [AuthCubit] User data loaded successfully');
        emit(AuthAuthenticated(user: user, isAdmin: isAdmin));
      } else {
        print('⚠️ [AuthCubit] User document not found');
        emit(AuthUnauthenticated());
      }
    } catch (e, stackTrace) {
      print('❌ [AuthCubit] Error loading user data: $e');
      print('📍 Stack trace: $stackTrace');
      emit(AuthError(e.toString()));
    } finally {
      _isLoadingUserData = false;
    }
  }

  Future<void> signIn(String email, String password) async {
    emit(AuthLoading());
    try {
      print('🔄 [AuthCubit] Signing in user: $email');
      final credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      print('✅ [AuthCubit] Firebase authentication successful');
      
      // Load user data immediately instead of waiting for authStateChanges
      // This prevents the delay and infinite loading
      if (credential.user != null) {
        await _loadUserData(credential.user!.uid);
      }
    } on FirebaseAuthException catch (e, stackTrace) {
      print('❌ [AuthCubit] Firebase auth error during sign in: ${e.code} - ${e.message}');
      print('📍 Stack trace: $stackTrace');
      emit(AuthError(e.message ?? 'Sign in failed'));
    } catch (e, stackTrace) {
      print('❌ [AuthCubit] Unexpected error during sign in: $e');
      print('📍 Stack trace: $stackTrace');
      emit(AuthError(e.toString()));
    }
  }

  Future<void> register({
    required String email,
    required String password,
    required String fullName,
    required String phoneNumber,
    String? profilePicture,
  }) async {
    emit(AuthLoading());
    try {
      print('🔄 [AuthCubit] Starting user registration for: $email');
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      await credential.user?.updateDisplayName(fullName);

      await _firestore.ensureUserDocument(
        credential.user!,
        fullName: fullName,
        phoneNumber: phoneNumber,
        profilePicture: profilePicture,
      );

      print('✅ [AuthCubit] User registered successfully: ${credential.user?.uid}');
      
      // Sign out the user immediately after registration
      // They need to sign in manually
      await _auth.signOut();
      
      // Emit success state (not authenticated, so they go back to login)
      emit(AuthRegistrationSuccess());
    } on FirebaseAuthException catch (e, stackTrace) {
      print('❌ [AuthCubit] Firebase auth error during registration: ${e.code} - ${e.message}');
      print('📍 Stack trace: $stackTrace');
      emit(AuthError(e.message ?? 'Registration failed'));
    } catch (e, stackTrace) {
      print('❌ [AuthCubit] Unexpected error during registration: $e');
      print('📍 Stack trace: $stackTrace');
      emit(AuthError(e.toString()));
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    try {
      print('🔄 [AuthCubit] Sending password reset email to: $email');
      await _auth.sendPasswordResetEmail(email: email);
      print('✅ [AuthCubit] Password reset email sent successfully');
      emit(AuthPasswordResetSent());
    } on FirebaseAuthException catch (e, stackTrace) {
      print('❌ [AuthCubit] Firebase auth error sending reset email: ${e.code} - ${e.message}');
      print('📍 Stack trace: $stackTrace');
      emit(AuthError(e.message ?? 'Failed to send reset email'));
    } catch (e, stackTrace) {
      print('❌ [AuthCubit] Unexpected error sending reset email: $e');
      print('📍 Stack trace: $stackTrace');
      emit(AuthError(e.toString()));
    }
  }

  Future<void> signOut() async {
    try {
      print('🔄 [AuthCubit] Signing out user');
      await _auth.signOut();
      print('✅ [AuthCubit] User signed out successfully');
      emit(AuthUnauthenticated());
    } catch (e, stackTrace) {
      print('❌ [AuthCubit] Error during sign out: $e');
      print('📍 Stack trace: $stackTrace');
      // Still emit unauthenticated even if sign out fails
      emit(AuthUnauthenticated());
    }
  }

  Future<void> reloadUserData() async {
    final user = _auth.currentUser;
    if (user != null) {
      await _loadUserData(user.uid);
    }
  }
}

