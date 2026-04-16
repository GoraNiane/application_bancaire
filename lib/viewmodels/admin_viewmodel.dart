import 'package:flutter/foundation.dart';
import '../services/firestore_service.dart';
import '../models/user_model.dart' as models;
import '../models/account_model.dart';
import '../models/transaction_model.dart' as models;
import 'dart:math';

/// ViewModel for admin dashboard - follows MVVM pattern
class AdminViewModel extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();

  List<models.User> _users = [];
  List<Account> _accounts = [];
  List<models.Transaction> _recentTransactions = [];
  bool _isLoading = false;
  String? _errorMessage;
  int _totalUsers = 0;
  int _totalAccounts = 0;
  double _todayVolume = 0.0;
  Map<models.TransactionType, double> _volumeByType = {};

  List<models.User> get users => _users;
  List<Account> get accounts => _accounts;
  List<models.Transaction> get recentTransactions => _recentTransactions;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  int get totalUsers => _totalUsers;
  int get totalAccounts => _totalAccounts;
  double get todayVolume => _todayVolume;
  Map<models.TransactionType, double> get volumeByType => _volumeByType;

  /// Load dashboard statistics
  Future<void> loadDashboardStats() async {
    _setLoading(true);
    _clearError();

    try {
      // Load counts
      _totalUsers = await _firestoreService.getTotalUsersCount();
      _totalAccounts = await _firestoreService.getTotalAccountsCount();
      _todayVolume = await _firestoreService.getTodayTransactionVolume();
      _volumeByType = await _firestoreService.getTransactionVolumeByType();

      notifyListeners();
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  /// Load all users (admin)
  Future<void> loadAllUsers() async {
    _setLoading(true);
    _clearError();

    try {
      _users = await _firestoreService.getAllUsers();
      notifyListeners();
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  /// Load all accounts (admin)
  Future<void> loadAllAccounts() async {
    _setLoading(true);
    _clearError();

    try {
      _accounts = await _firestoreService.getAllAccounts();
      notifyListeners();
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  /// Load recent transactions (admin)
  Future<void> loadRecentTransactions() async {
    _setLoading(true);
    _clearError();

    try {
      _recentTransactions = await _firestoreService.getAllTransactions();
      notifyListeners();
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  /// Suspend/activate user account
  Future<bool> toggleUserStatus(String userId, bool isActive) async {
    try {
      await _firestoreService.updateUser(userId, {'isActive': isActive});
      // Update local list
      final index = _users.indexWhere((u) => u.id == userId);
      if (index != -1) {
        _users[index] = _users[index].copyWith(isActive: isActive);
        notifyListeners();
      }
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
  }

  /// Suspend/activate bank account
  Future<bool> toggleAccountStatus(String accountId, bool isActive) async {
    try {
      await _firestoreService.updateAccountStatus(accountId, isActive);
      // Update local list
      final index = _accounts.indexWhere((a) => a.id == accountId);
      if (index != -1) {
        _accounts[index] = _accounts[index].copyWith(isActive: isActive);
        notifyListeners();
      }
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
  }

  /// Delete user and associated accounts (admin only)
  Future<bool> deleteUser(String userId) async {
    try {
      // Get user's accounts
      final accounts = await _firestoreService.getAccountsByUserId(userId);
      // Delete accounts (Firestore security rules should cascade)
      for (final account in accounts) {
        await _firestoreService.updateAccountStatus(account.id, false);
      }
      // Delete user
      await _firestoreService.deleteUser(userId);
      _users.removeWhere((u) => u.id == userId);
      notifyListeners();
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
  }

  /// Create a new bank account for a user (admin only)
  Future<bool> createAccount({
    required String userId,
    required AccountType accountType,
    double initialBalance = 0.0,
  }) async {
    try {
      // Verify user exists
      final user = await _firestoreService.getUserById(userId);
      if (user == null) {
        _setError('Utilisateur non trouvé');
        return false;
      }

      // Generate account ID and number
      final accountId = DateTime.now().millisecondsSinceEpoch.toString();
      final random = Random();
      final accountNumber = List.generate(10, (_) => random.nextInt(10)).join();

      final account = Account(
        id: accountId,
        userId: userId,
        accountNumber: accountNumber,
        balance: initialBalance,
        accountType: accountType,
        createdAt: DateTime.now(),
        isActive: true,
      );

      await _firestoreService.createAccount(account);

      // If initial balance >0, create a deposit transaction
      if (initialBalance > 0) {
        final txId = DateTime.now().millisecondsSinceEpoch.toString() + '_dep';
        final tx = models.Transaction(
          id: txId,
          sourceAccountId: accountId,
          amount: initialBalance,
          type: models.TransactionType.deposit,
          description: 'Dépôt initial',
          timestamp: DateTime.now(),
        );
        await _firestoreService.createTransaction(tx);
      }

      // Refresh accounts list
      await loadAllAccounts();
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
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
