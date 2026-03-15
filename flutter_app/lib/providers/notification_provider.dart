import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:room_rental_app/models/general_notification.dart';

class AppNotification with ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  List<GeneralNotification> _notifications = [];
  StreamSubscription<QuerySnapshot>? _subscription;

  List<GeneralNotification> get notifications => List.unmodifiable(_notifications);

  int get unreadCount => _notifications.where((n) => !n.isRead).length;

  bool _isDisposed = false;

  void startListening({
    required String userId,
    required String role,
  }) {
    _subscription?.cancel();

    _subscription = _firestore
        .collection('generalnotifications')
        .where('userId', isEqualTo: userId)
        .where('role', isEqualTo: role)
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots()
        .listen((snapshot) {
      if (_isDisposed) return;

      _notifications = snapshot.docs
          .map((doc) => GeneralNotification.fromMap(doc.data(), doc.id))
          .toList();

      notifyListeners();
    }, onError: (error) {
      debugPrint('Lỗi lắng nghe thông báo: $error');
    });
  }

  Future<void> markAsRead(String notificationId) async {
    try {
      await _firestore
          .collection('generalnotifications')
          .doc(notificationId)
          .update({'isRead': true});

      final index = _notifications.indexWhere((n) => n.id == notificationId);
      if (index != -1) {
        _notifications[index] = _notifications[index].copyWith(isRead: true);
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Lỗi đánh dấu đã đọc: $e');
    }
  }

  Future<void> markAllAsRead() async {
    final unreadNotifications = _notifications.where((n) => !n.isRead).toList();
    if (unreadNotifications.isEmpty) return;

    final batch = _firestore.batch();
    for (final n in unreadNotifications) {
      final ref = _firestore.collection('notifications').doc(n.id);
      batch.update(ref, {'isRead': true});
    }

    try {
      await batch.commit();

      _notifications = _notifications.map((n) => n.copyWith(isRead: true)).toList();
      notifyListeners();
    } catch (e) {
      debugPrint('Lỗi đánh dấu tất cả đã đọc: $e');
    }
  }

  void clear() {
    _subscription?.cancel();
    _subscription = null;
    _notifications.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _subscription?.cancel();
    super.dispose();
  }
}