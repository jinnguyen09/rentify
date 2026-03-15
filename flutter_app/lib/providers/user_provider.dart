import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/users.dart';

class UserProvider with ChangeNotifier {
  Users? _currentUser;
  bool _isLoading = false;

  Users? get currentUser => _currentUser;
  bool get isLoading => _isLoading;

  Future<void> loadCurrentUser() async {
    final fbUser = FirebaseAuth.instance.currentUser;
    if (fbUser == null) {
      _currentUser = null;
      notifyListeners();
      return;
    }
    return loadUserByUid(fbUser.uid);
  }

  Future<void> loadUserByUid(String uid) async {
    _isLoading = true;
    notifyListeners();

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();

      if (doc.exists) {
        _currentUser = Users.fromJson(doc.data()!);
      } else {
        final fbUser = FirebaseAuth.instance.currentUser;
        _currentUser = Users(
          userId: uid,
          name: fbUser?.displayName ?? 'Người dùng VinhNest',
          email: fbUser?.email ?? "",
          avatar: fbUser?.photoURL,
          phone: null,
          gender: null,
          role: "user",
          status: "active",
          plan: "free",
          createAt: Timestamp.now(),
          updateAt: Timestamp.now(),
        );
        await saveUserToFirestore();
      }
    } catch (e) {
      debugPrint("Lỗi load user: $e");
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> updateUser({
    required String name,
    required String phone,
    String? gender,
    String? avatar,
    String? plan,
  }) async {
    if (_currentUser == null) return;
    _isLoading = true;
    notifyListeners();

    try {
      _currentUser = Users(
        userId: _currentUser!.userId,
        name: name.trim(),
        email: _currentUser!.email,
        phone: phone.trim().isEmpty ? null : phone.trim(),
        avatar: avatar ?? _currentUser!.avatar,
        gender: gender,
        role: _currentUser!.role,
        plan: plan ?? _currentUser!.plan,
        status: _currentUser!.status,
        createAt: _currentUser!.createAt,
        updateAt: Timestamp.now(),
      );
      await saveUserToFirestore();
    } catch (e) {
      debugPrint("Lỗi cập nhật: $e");
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<Map<String, dynamic>> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null || user.email == null) {
        return {'success': false, 'message': 'Không tìm thấy người dùng.'};
      }

      AuthCredential credential = EmailAuthProvider.credential(
        email: user.email!,
        password: oldPassword,
      );

      await user.reauthenticateWithCredential(credential);
      await user.updatePassword(newPassword);

      return {'success': true, 'message': 'Đổi mật khẩu thành công!'};
    } on FirebaseAuthException catch (e) {
      String message = 'Đã xảy ra lỗi.';
      if (e.code == 'wrong-password')
        message = 'Mật khẩu cũ không đúng.';
      else if (e.code == 'weak-password')
        message = 'Mật khẩu mới quá yếu.';
      return {'success': false, 'message': message};
    } catch (e) {
      return {'success': false, 'message': 'Lỗi kết nối.'};
    }
  }

  Future<void> saveUserToFirestore() async {
    if (_currentUser == null) return;
    await FirebaseFirestore.instance
        .collection('users')
        .doc(_currentUser!.userId)
        .set(_currentUser!.toJson(), SetOptions(merge: true));
  }

  void clear() {
    _currentUser = null;
    notifyListeners();
  }
}
