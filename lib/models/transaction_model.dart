import 'package:cloud_firestore/cloud_firestore.dart';

/// Transaction type enumeration
enum TransactionType {
  deposit, // Credit to account
  withdrawal, // Debit from account
  transfer, // Transfer between accounts
  fee, // Fee deduction
}

/// Transaction model representing a financial transaction
class Transaction {
  final String id;
  final String sourceAccountId;
  final String? destinationAccountId;
  final double amount;
  final TransactionType type;
  final String? description;
  final DateTime timestamp;
  final double? fee;
  final String? reference;

  Transaction({
    required this.id,
    required this.sourceAccountId,
    this.destinationAccountId,
    required this.amount,
    required this.type,
    this.description,
    required this.timestamp,
    this.fee,
    this.reference,
  });

  /// Get net amount after fees
  double get netAmount => amount - (fee ?? 0);

  /// Create Transaction from Firestore map
  factory Transaction.fromMap(Map<String, dynamic> map, String id) {
    return Transaction(
      id: id,
      sourceAccountId: map['sourceAccountId'] ?? '',
      destinationAccountId: map['destinationAccountId'],
      amount: (map['amount'] ?? 0.0).toDouble(),
      type: TransactionType.values.firstWhere(
        (t) => t.name == map['type'],
        orElse: () => TransactionType.withdrawal,
      ),
      description: map['description'],
      timestamp: (map['timestamp'] as Timestamp).toDate(),
      fee: map['fee']?.toDouble(),
      reference: map['reference'],
    );
  }

  /// Convert Transaction to Firestore map
  Map<String, dynamic> toMap() {
    return {
      'sourceAccountId': sourceAccountId,
      'destinationAccountId': destinationAccountId,
      'amount': amount,
      'type': type.name,
      'description': description,
      'timestamp': Timestamp.fromDate(timestamp),
      'fee': fee,
      'reference': reference,
    };
  }

  /// Create a copy with modified fields
  Transaction copyWith({
    String? id,
    String? sourceAccountId,
    String? destinationAccountId,
    double? amount,
    TransactionType? type,
    String? description,
    DateTime? timestamp,
    double? fee,
    String? reference,
  }) {
    return Transaction(
      id: id ?? this.id,
      sourceAccountId: sourceAccountId ?? this.sourceAccountId,
      destinationAccountId: destinationAccountId ?? this.destinationAccountId,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      description: description ?? this.description,
      timestamp: timestamp ?? this.timestamp,
      fee: fee ?? this.fee,
      reference: reference ?? this.reference,
    );
  }

  @override
  String toString() {
    return 'Transaction{id: $id, amount: $amount, type: $type, timestamp: $timestamp}';
  }
}
