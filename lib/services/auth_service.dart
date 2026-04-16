import 'package:firebase_auth/firebase_auth.dart';

/// Singleton service for authentication management
/// Uses Singleton pattern to maintain a single instance throughout the app
class AuthService {
  // Private static instance
  static final AuthService _instance = AuthService._internal();
  // Firebase Auth instance
  final FirebaseAuth _auth = FirebaseAuth.instance;
  // Current user stream
  final Stream<User?> _userStream;

  // Private constructor
  AuthService._internal()
    : _userStream = FirebaseAuth.instance.authStateChanges();

  /// Get the singleton instance
  factory AuthService() {
    return _instance;
  }

  /// Get current user
  User? get currentUser => _auth.currentUser;

  /// Get user stream for auth state changes
  Stream<User?> get userStream => _userStream;

  /// Sign in with email and password
  Future<UserCredential?> signInWithEmailAndPassword(
    String email,
    String password,
  ) async {
    try {
      return await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    } catch (e) {
      rethrow;
    }
  }

  /// Register with email and password
  Future<UserCredential?> registerWithEmailAndPassword(
    String email,
    String password,
    String fullName,
  ) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      // Update display name
      await credential.user?.updateDisplayName(fullName);
      return credential;
    } catch (e) {
      rethrow;
    }
  }

  /// Sign out
  Future<void> signOut() async {
    await _auth.signOut();
  }

  /// Get user ID
  String? getUserId() {
    return _auth.currentUser?.uid;
  }

  /// Check if user is authenticated
  bool isAuthenticated() {
    return _auth.currentUser != null;
  }

  /// Check if current user is admin
  Future<bool> isAdmin() async {
    final userId = getUserId();
    if (userId == null) return false;
    // This should be checked from Firestore user document
    // Temporary implementation
    return false;
  }

  /// Get user email
  String? getEmail() {
    return _auth.currentUser?.email;
  }

  /// Get user display name
  String? getDisplayName() {
    return _auth.currentUser?.displayName;
  }
}
