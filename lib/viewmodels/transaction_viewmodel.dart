import 'package:flutter/foundation.dart';
import '../services/firestore_service.dart';
import '../models/account_model.dart';
import '../models/transaction_model.dart' as models;
import '../patterns/transfer_fee_strategy.dart';
import '../patterns/transaction_observer.dart';

/// ViewModel for transactions and transfers - follows MVVM pattern
class TransactionViewModel extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();
  final FeeCalculator _feeCalculator = FeeCalculator(StandardFeeStrategy());

  List<models.Transaction> _transactions = [];
  List<models.Transaction> _receivedTransactions = [];
  bool _isLoading = false;
  String? _errorMessage;
  double? _transferFee;

  List<models.Transaction> get transactions => _transactions;
  List<models.Transaction> get receivedTransactions => _receivedTransactions;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  double? get transferFee => _transferFee;

  /// Load transactions for an account
  Future<void> loadTransactions(String accountId) async {
    _setLoading(true);
    _clearError();

    try {
      _transactions = await _firestoreService.getAccountTransactions(accountId);
      _receivedTransactions = await _firestoreService.getReceivedTransactions(
        accountId,
      );
      notifyListeners();
    } catch (e) {
      _setError(e.toString());
    } finally {
      _setLoading(false);
    }
  }

  /// Calculate transfer fee based on amount and account type
  double calculateTransferFee(double amount, AccountType accountType) {
    final fee = _feeCalculator.calculate(amount, accountType);
    _transferFee = fee;
    notifyListeners();
    return fee;
  }

  /// Execute a transfer between accounts
  Future<models.Transaction?> transfer({
    required String sourceAccountId,
    required String destinationAccountId,
    required double amount,
    String? description,
  }) async {
    _setLoading(true);
    _clearError();

    try {
      // Get source and destination accounts
      final sourceAccount = await _firestoreService.getAccountById(
        sourceAccountId,
      );
      final destAccount = await _firestoreService.getAccountById(
        destinationAccountId,
      );

      if (sourceAccount == null || destAccount == null) {
        throw Exception('Compte introuvable');
      }

      if (!sourceAccount.isActive || !destAccount.isActive) {
        throw Exception('Le compte source ou destination est suspendu');
      }

      // Check sufficient balance
      if (sourceAccount.balance < amount) {
        throw Exception('Solde insuffisant');
      }

      // Calculate fee
      final fee = calculateTransferFee(amount, sourceAccount.accountType);
      final totalDebit = amount + fee;

      if (sourceAccount.balance < totalDebit) {
        throw Exception(
          'Solde insuffisant pour couvrir le transfert et les frais',
        );
      }

      // Generate transaction ID
      final transactionId = DateTime.now().millisecondsSinceEpoch.toString();

      // Create transaction record
      final transaction = models.Transaction(
        id: transactionId,
        sourceAccountId: sourceAccountId,
        destinationAccountId: destinationAccountId,
        amount: amount,
        type: models.TransactionType.transfer,
        description: description,
        timestamp: DateTime.now(),
        fee: fee,
        reference: 'TRF$transactionId',
      );

      // Execute transfer atomically
      await _firestoreService.createTransaction(transaction);

      // Update balances
      await _firestoreService.updateAccountBalance(
        sourceAccountId,
        sourceAccount.balance - totalDebit,
      );
      await _firestoreService.updateAccountBalance(
        destinationAccountId,
        destAccount.balance + amount,
      );

      // Add to local lists
      _transactions.insert(0, transaction);
      notifyListeners();

      // Notify observers about new transaction
      TransactionNotifier().addTransaction(transaction);

      return transaction;
    } catch (e) {
      _setError(e.toString());
      return null;
    } finally {
      _setLoading(false);
    }
  }

  /// Clear transfer fee
  void clearFee() {
    _transferFee = null;
    notifyListeners();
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
