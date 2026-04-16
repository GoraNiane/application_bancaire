import 'package:flutter/foundation.dart' show VoidCallback;
import '../models/transaction_model.dart';

/// Observer interface for transaction notifications
abstract class TransactionObserver {
  void onTransactionAdded(Transaction transaction);
  void onTransactionUpdated(Transaction transaction);
  void onTransactionRemoved(String transactionId);
}

/// Observable subject that manages observers and notifies them
class TransactionNotifier {
  // Singleton instance
  static final TransactionNotifier _instance = TransactionNotifier._internal();
  factory TransactionNotifier() => _instance;
  TransactionNotifier._internal();

  final List<TransactionObserver> _observers = [];
  final List<Transaction> _transactions = [];

  /// Register an observer
  void attach(TransactionObserver observer) {
    if (!_observers.contains(observer)) {
      _observers.add(observer);
    }
  }

  /// Remove an observer
  void detach(TransactionObserver observer) {
    _observers.remove(observer);
  }

  /// Add a new transaction and notify observers
  void addTransaction(Transaction transaction) {
    _transactions.add(transaction);
    _notifyObservers(() {
      for (final observer in _observers) {
        observer.onTransactionAdded(transaction);
      }
    });
  }

  /// Update a transaction and notify observers
  void updateTransaction(Transaction transaction) {
    final index = _transactions.indexWhere((t) => t.id == transaction.id);
    if (index != -1) {
      _transactions[index] = transaction;
      _notifyObservers(() {
        for (final observer in _observers) {
          observer.onTransactionUpdated(transaction);
        }
      });
    }
  }

  /// Remove a transaction and notify observers
  void removeTransaction(String transactionId) {
    _transactions.removeWhere((t) => t.id == transactionId);
    _notifyObservers(() {
      for (final observer in _observers) {
        observer.onTransactionRemoved(transactionId);
      }
    });
  }

  /// Get all transactions
  List<Transaction> get transactions => List.unmodifiable(_transactions);

  /// Notify all observers with batch operations
  void _notifyObservers(VoidCallback action) {
    action();
  }

  /// Clear all transactions (useful for testing)
  void clear() {
    _transactions.clear();
  }
}
