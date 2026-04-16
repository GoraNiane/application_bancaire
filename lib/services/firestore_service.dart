import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart' as models;
import '../models/account_model.dart';
import '../models/transaction_model.dart' as models;
import 'auth_service.dart';

/// Firebase Firestore service - Singleton for database operations
class FirestoreService {
  // Singleton instance
  static final FirestoreService _instance = FirestoreService._internal();
  factory FirestoreService() => _instance;
  FirestoreService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthService _auth = AuthService();

  // Collection references
  CollectionReference get _usersCollection => _firestore.collection('users');
  CollectionReference get _accountsCollection =>
      _firestore.collection('accounts');
  CollectionReference get _transactionsCollection =>
      _firestore.collection('transactions');

  // ==================== User Operations ====================

  /// Create a new user document in Firestore
  Future<void> createUser(models.User user) async {
    await _usersCollection.doc(user.id).set(user.toMap());
  }

  /// Get user by ID
  Future<models.User?> getUserById(String userId) async {
    final doc = await _usersCollection.doc(userId).get();
    if (doc.exists) {
      return models.User.fromMap(doc.data() as Map<String, dynamic>, doc.id);
    }
    return null;
  }

  /// Update user data
  Future<void> updateUser(String userId, Map<String, dynamic> data) async {
    await _usersCollection.doc(userId).update(data);
  }

  /// Delete user
  Future<void> deleteUser(String userId) async {
    await _usersCollection.doc(userId).delete();
  }

  /// Get all users (admin only)
  Future<List<models.User>> getAllUsers() async {
    final snapshot = await _usersCollection.get();
    return snapshot.docs
        .map(
          (doc) =>
              models.User.fromMap(doc.data() as Map<String, dynamic>, doc.id),
        )
        .toList();
  }

  /// Stream user data in real-time
  Stream<models.User?> streamUser(String userId) {
    return _usersCollection.doc(userId).snapshots().map((doc) {
      if (doc.exists) {
        return models.User.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }
      return null;
    });
  }

  // ==================== Account Operations ====================

  /// Create a new account
  Future<void> createAccount(Account account) async {
    await _accountsCollection.doc(account.id).set(account.toMap());
    // Link account to user
    await _usersCollection.doc(account.userId).update({
      'accountIds': FieldValue.arrayUnion([account.id]),
    });
  }

  /// Get account by ID
  Future<Account?> getAccountById(String accountId) async {
    final doc = await _accountsCollection.doc(accountId).get();
    if (doc.exists) {
      return Account.fromMap(doc.data() as Map<String, dynamic>, doc.id);
    }
    return null;
  }

  /// Get account by account number
  Future<Account?> getAccountByNumber(String accountNumber) async {
    final snapshot = await _accountsCollection
        .where('accountNumber', isEqualTo: accountNumber)
        .limit(1)
        .get();
    if (snapshot.docs.isNotEmpty) {
      return Account.fromMap(
        snapshot.docs.first.data() as Map<String, dynamic>,
        snapshot.docs.first.id,
      );
    }
    return null;
  }

  /// Get all accounts for a specific user
  Future<List<Account>> getAccountsByUserId(String userId) async {
    final snapshot = await _accountsCollection
        .where('userId', isEqualTo: userId)
        .get();
    return snapshot.docs
        .map(
          (doc) => Account.fromMap(doc.data() as Map<String, dynamic>, doc.id),
        )
        .toList();
  }

  /// Update account balance
  Future<void> updateAccountBalance(String accountId, double newBalance) async {
    await _accountsCollection.doc(accountId).update({'balance': newBalance});
  }

  /// Update account status (active/suspended)
  Future<void> updateAccountStatus(String accountId, bool isActive) async {
    await _accountsCollection.doc(accountId).update({'isActive': isActive});
  }

  /// Get all accounts (admin only)
  Future<List<Account>> getAllAccounts() async {
    final snapshot = await _accountsCollection.get();
    return snapshot.docs
        .map(
          (doc) => Account.fromMap(doc.data() as Map<String, dynamic>, doc.id),
        )
        .toList();
  }

  /// Stream account data in real-time
  Stream<Account?> streamAccount(String accountId) {
    return _accountsCollection.doc(accountId).snapshots().map((doc) {
      if (doc.exists) {
        return Account.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }
      return null;
    });
  }

  // ==================== Transaction Operations ====================

  /// Create a new transaction
  Future<void> createTransaction(models.Transaction transaction) async {
    await _transactionsCollection.doc(transaction.id).set(transaction.toMap());
  }

  /// Get transaction by ID
  Future<models.Transaction?> getTransactionById(String transactionId) async {
    final doc = await _transactionsCollection.doc(transactionId).get();
    if (doc.exists) {
      return models.Transaction.fromMap(
        doc.data() as Map<String, dynamic>,
        doc.id,
      );
    }
    return null;
  }

  /// Get transactions for a specific account (sent)
  Future<List<models.Transaction>> getAccountTransactions(
    String accountId,
  ) async {
    final snapshot = await _transactionsCollection
        .where('sourceAccountId', isEqualTo: accountId)
        .orderBy('timestamp', descending: true)
        .limit(100)
        .get();
    return snapshot.docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      return models.Transaction.fromMap(data, doc.id);
    }).toList();
  }

  /// Get transactions received by an account
  Future<List<models.Transaction>> getReceivedTransactions(
    String accountId,
  ) async {
    final snapshot = await _transactionsCollection
        .where('destinationAccountId', isEqualTo: accountId)
        .orderBy('timestamp', descending: true)
        .limit(100)
        .get();
    return snapshot.docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      return models.Transaction.fromMap(data, doc.id);
    }).toList();
  }

  /// Get all transactions (admin only)
  Future<List<models.Transaction>> getAllTransactions() async {
    final snapshot = await _transactionsCollection
        .orderBy('timestamp', descending: true)
        .limit(500)
        .get();
    return snapshot.docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      return models.Transaction.fromMap(data, doc.id);
    }).toList();
  }

  /// Stream transactions for an account in real-time
  Stream<List<models.Transaction>> streamAccountTransactions(String accountId) {
    return _transactionsCollection
        .where('sourceAccountId', isEqualTo: accountId)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return models.Transaction.fromMap(data, doc.id);
          }).toList(),
        );
  }

  // ==================== Statistics (Admin) ====================

  /// Get total number of users
  Future<int> getTotalUsersCount() async {
    final snapshot = await _usersCollection.count().get();
    return snapshot.count ?? 0;
  }

  /// Get total number of accounts
  Future<int> getTotalAccountsCount() async {
    final snapshot = await _accountsCollection.count().get();
    return snapshot.count ?? 0;
  }

  /// Get total amount of transactions today
  Future<double> getTodayTransactionVolume() async {
    final startOfDay = DateTime.now().subtract(const Duration(days: 1));
    final snapshot = await _transactionsCollection
        .where('timestamp', isGreaterThanOrEqualTo: startOfDay)
        .get();
    double total = 0.0;
    for (final doc in snapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      final amount = data['amount'] as num?;
      if (amount != null) {
        total += amount.toDouble();
      }
    }
    return total;
  }

  /// Get transaction volume by type for a period
  Future<Map<models.TransactionType, double>> getTransactionVolumeByType({
    int days = 30,
  }) async {
    final startDate = DateTime.now().subtract(Duration(days: days));
    final snapshot = await _transactionsCollection
        .where('timestamp', isGreaterThanOrEqualTo: startDate)
        .get();

    final Map<models.TransactionType, double> volumeByType = {};
    for (final doc in snapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      final typeString = data['type'] as String?;
      if (typeString != null) {
        final type = models.TransactionType.values.firstWhere(
          (t) => t.name == typeString,
          orElse: () => models.TransactionType.withdrawal,
        );
        final amount = data['amount'] as num?;
        if (amount != null) {
          volumeByType[type] = (volumeByType[type] ?? 0.0) + amount.toDouble();
        }
      }
    }
    return volumeByType;
  }
}
