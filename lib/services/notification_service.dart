import 'package:firebase_messaging/firebase_messaging.dart';

/// Firebase Cloud Messaging service for push notifications
/// Uses Observer pattern to notify listeners of incoming messages
class NotificationService {
  // Singleton instance
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  // Observer pattern components
  final List<Function(Map<String, dynamic>)> _messageObservers = [];

  /// Initialize notifications
  Future<void> initialize() async {
    // Request permission
    await _requestPermission();

    // Handle foreground messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      _notifyObservers(message.data);
    });

    // Handle when app is opened from background
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      _notifyObservers(message.data);
    });

    // Get initial message if app was opened from terminated state
    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      _notifyObservers(initialMessage.data);
    }
  }

  /// Request notification permissions
  Future<void> _requestPermission() async {
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      // Get FCM token
      final token = await _messaging.getToken();
      print('FCM Token: $token');
    }
  }

  /// Subscribe to transaction credit notifications for a specific account
  Future<void> subscribeToAccountNotifications(String accountId) async {
    await _messaging.subscribeToTopic('account_$accountId');
  }

  /// Unsubscribe from account notifications
  Future<void> unsubscribeFromAccountNotifications(String accountId) async {
    await _messaging.unsubscribeFromTopic('account_$accountId');
  }

  /// Add observer for notification messages
  void addObserver(Function(Map<String, dynamic>) observer) {
    _messageObservers.add(observer);
  }

  /// Remove observer
  void removeObserver(Function(Map<String, dynamic>) observer) {
    _messageObservers.remove(observer);
  }

  /// Notify all observers of new message
  void _notifyObservers(Map<String, dynamic> data) {
    for (final observer in _messageObservers) {
      observer(data);
    }
  }

  /// Get FCM token for user
  Future<String?> getToken() async {
    return await _messaging.getToken();
  }
}
