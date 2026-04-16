import 'package:cloud_firestore/cloud_firestore.dart';

/// Account type enumeration for Strategy pattern
enum AccountType {
  standard, // Standard account with regular fees
  premium, // Premium account with reduced fees
  enterprise, // Enterprise account with custom fees
}

/// Account model representing a bank account
class Account {
  final String id;
  final String userId;
  final String accountNumber;
  final double balance;
  final AccountType accountType;
  final String currency;
  final DateTime createdAt;
  final bool isActive;
  final double? overdraftLimit;

  Account({
    required this.id,
    required this.userId,
    required this.accountNumber,
    required this.balance,
    required this.accountType,
    this.currency = 'EUR',
    required this.createdAt,
    this.isActive = true,
    this.overdraftLimit,
  });

  /// Get available balance including overdraft
  double get availableBalance => balance + (overdraftLimit ?? 0);

  /// Create Account from Firestore map
  factory Account.fromMap(Map<String, dynamic> map, String id) {
    return Account(
      id: id,
      userId: map['userId'] ?? '',
      accountNumber: map['accountNumber'] ?? '',
      balance: (map['balance'] ?? 0.0).toDouble(),
      accountType: AccountType.values.firstWhere(
        (t) => t.name == map['accountType'],
        orElse: () => AccountType.standard,
      ),
      currency: map['currency'] ?? 'EUR',
      createdAt: (map['createdAt'] as Timestamp).toDate(),
      isActive: map['isActive'] ?? true,
      overdraftLimit: map['overdraftLimit']?.toDouble(),
    );
  }

  /// Convert Account to Firestore map
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'accountNumber': accountNumber,
      'balance': balance,
      'accountType': accountType.name,
      'currency': currency,
      'createdAt': Timestamp.fromDate(createdAt),
      'isActive': isActive,
      'overdraftLimit': overdraftLimit,
    };
  }

  /// Create a copy with modified fields
  Account copyWith({
    String? id,
    String? userId,
    String? accountNumber,
    double? balance,
    AccountType? accountType,
    String? currency,
    DateTime? createdAt,
    bool? isActive,
    double? overdraftLimit,
  }) {
    return Account(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      accountNumber: accountNumber ?? this.accountNumber,
      balance: balance ?? this.balance,
      accountType: accountType ?? this.accountType,
      currency: currency ?? this.currency,
      createdAt: createdAt ?? this.createdAt,
      isActive: isActive ?? this.isActive,
      overdraftLimit: overdraftLimit ?? this.overdraftLimit,
    );
  }

  @override
  String toString() {
    return 'Account{id: $id, accountNumber: $accountNumber, balance: $balance, type: $accountType}';
  }
}
