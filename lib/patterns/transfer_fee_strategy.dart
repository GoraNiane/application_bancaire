import '../models/account_model.dart';

/// Strategy interface for calculating transfer fees
abstract class TransferFeeStrategy {
  /// Calculate fee based on amount and account type
  double calculateFee(double amount, AccountType accountType);

  /// Get strategy name for display
  String get strategyName;
}

/// Standard account fee strategy: 1% minimum 1€
class StandardFeeStrategy implements TransferFeeStrategy {
  @override
  double calculateFee(double amount, AccountType accountType) {
    final fee = amount * 0.01;
    return fee < 1.0 ? 1.0 : fee;
  }

  @override
  String get strategyName => 'Standard (1% min 1€)';
}

/// Premium account fee strategy: 0.5% minimum 0.50€
class PremiumFeeStrategy implements TransferFeeStrategy {
  @override
  double calculateFee(double amount, AccountType accountType) {
    final fee = amount * 0.005;
    return fee < 0.50 ? 0.50 : fee;
  }

  @override
  String get strategyName => 'Premium (0.5% min 0.50€)';
}

/// Enterprise account fee strategy: Fixed 0.10€ per transfer
class EnterpriseFeeStrategy implements TransferFeeStrategy {
  @override
  double calculateFee(double amount, AccountType accountType) {
    return 0.10;
  }

  @override
  String get strategyName => 'Enterprise (0.10€ fix)';
}

/// Context class that uses the strategy
class FeeCalculator {
  TransferFeeStrategy _strategy;

  FeeCalculator(this._strategy);

  /// Set the strategy based on account type
  void setStrategy(AccountType accountType) {
    switch (accountType) {
      case AccountType.standard:
        _strategy = StandardFeeStrategy();
        break;
      case AccountType.premium:
        _strategy = PremiumFeeStrategy();
        break;
      case AccountType.enterprise:
        _strategy = EnterpriseFeeStrategy();
        break;
    }
  }

  /// Calculate fee for given amount and account type
  double calculate(double amount, AccountType accountType) {
    // Auto-select strategy based on account type
    setStrategy(accountType);
    return _strategy.calculateFee(amount, accountType);
  }

  /// Get current strategy name
  String get currentStrategyName => _strategy.strategyName;
}
