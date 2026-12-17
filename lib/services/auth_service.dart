import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ==========================================
  // AUTHENTICATION STATE
  // ==========================================

  User? get currentUser => _auth.currentUser;

  String? get currentUserId => _auth.currentUser?.uid;

  bool get isSignedIn => _auth.currentUser != null;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // ==========================================
  // REGISTRATION
  // ==========================================

  Future<UserCredential> register({
    required String name,
    required String email,
    required String password,
    required String phoneNo,
    required String role,
  }) async {
    final cleanName = name.trim();
    final cleanEmail = email.trim();
    final cleanPhoneNo = phoneNo.trim();

    if (cleanName.isEmpty || cleanEmail.isEmpty || cleanPhoneNo.isEmpty) {
      throw ArgumentError('Name, email and phone number are required.');
    }

    if (password.length < 6) {
      throw ArgumentError('Password must contain at least 6 characters.');
    }

    if (role != 'customer' && role != 'vendor') {
      throw ArgumentError('Invalid registration role.');
    }

    if (isSignedIn) {
      throw StateError('Please sign out before registering another account.');
    }

    // Create the Firebase Authentication account.
    final credential = await _auth.createUserWithEmailAndPassword(
      email: cleanEmail,
      password: password,
    );

    final user = credential.user!;

    try {
      // Create the corresponding Firestore profile.
      await completeRegistration(
        name: cleanName,
        phoneNo: cleanPhoneNo,
        role: role,
      );

      return credential;
    } catch (error) {
      // Preserve the Authentication account for recovery.
      await _auth.signOut();

      throw RegistrationException(uid: user.uid, cause: error);
    }
  }

  // ==========================================
  // REGISTRATION RECOVERY
  // ==========================================

  Future<void> completeRegistration({
    required String name,
    required String phoneNo,
    required String role,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('Please sign in before completing registration.');
    }

    final cleanName = name.trim();
    final cleanPhoneNo = phoneNo.trim();

    if (cleanName.isEmpty || cleanPhoneNo.isEmpty) {
      throw ArgumentError('Name and phone number are required.');
    }

    if (role != 'customer' && role != 'vendor') {
      throw ArgumentError('Invalid registration role.');
    }

    final email = user.email;

    if (email == null) {
      throw StateError('The authenticated account has no email address.');
    }

    final userRef = _firestore.collection('users').doc(user.uid);

    await _firestore.runTransaction((transaction) async {
      final existingProfile = await transaction.get(userRef);

      // Never overwrite an existing user profile.
      if (existingProfile.exists) {
        return;
      }

      transaction.set(userRef, {
        'role': role,
        'name': cleanName,
        'email': email,
        'phone_no': cleanPhoneNo,
        'approval_status': role == 'customer' ? 'approved' : 'pending',
        'account_status': 'active',
        'approved_by': null,
        'approved_at': null,
        'created_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
      });
    });
  }

  // ==========================================
  // LOGIN
  // ==========================================

  Future<UserCredential> login({
    required String email,
    required String password,
  }) async {
    if (email.trim().isEmpty || password.isEmpty) {
      throw ArgumentError('Email and password are required.');
    }

    return await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  // ==========================================
  // LOGOUT
  // ==========================================

  Future<void> logout() async {
    await _auth.signOut();
  }
}

// Represents a registration failure after the
// Firebase Authentication account has been created.
class RegistrationException implements Exception {
  final String uid;
  final Object cause;

  const RegistrationException({required this.uid, required this.cause});

  @override
  String toString() {
    return 'Account created, but profile setup could not '
        'be confirmed. Please recover your registration.';
  }
}
