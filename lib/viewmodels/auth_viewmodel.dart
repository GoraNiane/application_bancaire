import 'package:flutter/foundation.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../models/user_model.dart' as models;

/// ViewModel for authentication - follows MVVM pattern
class AuthViewModel extends ChangeNotifier {
  final AuthService _authService = AuthService();
  final FirestoreService _firestoreService = FirestoreService();

  models.User? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;
  bool _isAdmin = false;

  models.User? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _authService.isAuthenticated();
  bool get isAdmin => _isAdmin;
  Stream<dynamic> get userStream => _authService.userStream;

  AuthViewModel() {
    // Listen to auth state changes
    _authService.userStream.listen((user) async {
      if (user != null) {
        // Load additional user data from Firestore
        final firestoreUser = await _firestoreService.getUserById(user.uid);
        if (firestoreUser != null) {
          _currentUser = firestoreUser;
          // Check if admin
          _isAdmin = firestoreUser.role == models.UserRole.admin;
        }
      } else {
        _currentUser = null;
        _isAdmin = false;
      }
      notifyListeners();
    });
  }

  /// Sign in with email and password
  Future<bool> signIn(String email, String password) async {
    _setLoading(true);
    _clearError();

    try {
      await _authService.signInWithEmailAndPassword(email, password);
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Register new user
  Future<bool> register({
    required String email,
    required String password,
    required String fullName,
    required models.UserRole role,
  }) async {
    _setLoading(true);
    _clearError();

    try {
      final credential = await _authService.registerWithEmailAndPassword(
        email,
        password,
        fullName,
      );

      if (credential != null && credential.user != null) {
        final user = models.User(
          id: credential.user!.uid,
          email: email,
          fullName: fullName,
          role: role,
          createdAt: DateTime.now(),
        );
        await _firestoreService.createUser(user);
        return true;
      }
      return false;
    } catch (e) {
      _setError(e.toString());
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Sign out
  Future<void> signOut() async {
    await _authService.signOut();
    _currentUser = null;
    _isAdmin = false;
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String error) {
    _errorMessage = error;
    notifyListeners();
  }

  void _clearError() {
    _errorMessage = null;
  }
}
