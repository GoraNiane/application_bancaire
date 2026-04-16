import 'package:flutter/foundation.dart';
import '../services/firestore_service.dart';
import '../services/notification_service.dart';
import '../models/account_model.dart';
import '../models/transaction_model.dart' as models;

/// ViewModel for account management - follows MVVM pattern
class AccountViewModel extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();

  Account? _currentAccount;
  List<Account> _accounts = [];
  bool _isLoading = false;
  String? _errorMessage;
  Stream<Account?>? _accountStream;

  Account? get currentAccount => _currentAccount;
  List<Account> get accounts => _accounts;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  String? _currentAccountId;

  /// Load accounts for a specific user
  Future<void> loadAccounts(String userId) async {
    _setLoading(true);
    _clearError();

    try {
      final accounts = await _firestoreService.getAccountsByUserId(userId);
      _accounts = accounts;
      if (accounts.isNotEmpty) {
        _currentAccount = accounts.first;
        _currentAccountId = _currentAccount!.id;
        // Subscribe to FCM notifications for these accounts
        final notificationService = NotificationService();
        for (final account in accounts) {
          await notificationService.subscribeToAccountNotifications(account.id);
        }
      }
      notifyListeners();
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  /// Load single account by ID
  Future<void> loadAccount(String accountId) async {
    _setLoading(true);
    _clearError();

    try {
      _currentAccount = await _firestoreService.getAccountById(accountId);
      notifyListeners();
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  /// Get real-time stream for account updates
  Stream<Account?> getAccountStream(String accountId) {
    _accountStream = _firestoreService.streamAccount(accountId);
    return _accountStream!;
  }

  /// Get real-time stream for transactions
  Stream<List<models.Transaction>> getTransactionsStream(String accountId) {
    return _firestoreService.streamAccountTransactions(accountId);
  }

  /// Load transactions for an account (one-time fetch)
  Future<List<models.Transaction>> loadTransactions(String accountId) async {
    return await _firestoreService.getAccountTransactions(accountId);
  }

  /// Update account balance (for admin or internal use)
  Future<void> updateBalance(String accountId, double newBalance) async {
    try {
      await _firestoreService.updateAccountBalance(accountId, newBalance);
      // Update local cache
      if (_currentAccount?.id == accountId) {
        _currentAccount = _currentAccount!.copyWith(balance: newBalance);
        notifyListeners();
      }
    } catch (e) {
      _setError(e.toString());
    }
  }

  /// Suspend/activate account
  Future<void> setAccountStatus(String accountId, bool isActive) async {
    try {
      await _firestoreService.updateAccountStatus(accountId, isActive);
      if (_currentAccount?.id == accountId) {
        _currentAccount = _currentAccount!.copyWith(isActive: isActive);
        notifyListeners();
      }
    } catch (e) {
      _setError(e.toString());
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
