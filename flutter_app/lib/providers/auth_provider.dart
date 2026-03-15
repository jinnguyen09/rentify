import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

const String kDefaultAvatarUrl = 'gs://roomrental-d2361.firebasestorage.app/Avatar/Ren.png';

class AuthProvider with ChangeNotifier {
  String? _errorMessage;
  bool _isLoading = false;
  final _storage = const FlutterSecureStorage();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  User? _currentUser;
  User? get currentUser => _currentUser;

  String? get errorMessage => _errorMessage;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _currentUser != null;

  AuthProvider() {
    _auth.authStateChanges().listen((User? user) {
      _currentUser = user;
      notifyListeners();
    });
  }

  Future<Map<String, dynamic>?> login(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      _currentUser = userCredential.user;
      await _storage.write(key: 'uid', value: _currentUser!.uid);

      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(_currentUser!.uid)
          .get();

      if (!userDoc.exists) {
        _errorMessage = "Không tìm thấy dữ liệu người dùng!";
        _isLoading = false;
        notifyListeners();
        return null;
      }

      String role = userDoc.get("role");
      _isLoading = false;
      notifyListeners();

      return {"success": true, "role": role, "uid": _currentUser!.uid};
    } catch (e) {
      _errorMessage = _handleAuthError(e);
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  Future<bool> register(
    String name,
    String email,
    String password,
    String confirmPassword, {
    String? phone,
    required String role,
  }) async {
    if (password != confirmPassword) {
      _errorMessage = 'Mật khẩu xác nhận không khớp';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      UserCredential userCredential = await _auth
          .createUserWithEmailAndPassword(
            email: email.trim(),
            password: password.trim(),
          );

      final uid = userCredential.user!.uid;

      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'userId': uid,
        'name': name.trim(),
        'email': email.trim(),
        'phone': phone?.trim(),
        'role': role,
        'avatar': kDefaultAvatarUrl,
        'status': 'active',
        'plan': 'free',
        'gender': null,
        'createAt': FieldValue.serverTimestamp(),
        'updateAt': FieldValue.serverTimestamp(),
      });

      await _storage.write(key: 'uid', value: uid);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = _handleAuthError(e);
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  String _handleAuthError(dynamic e) {
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'email-already-in-use':
          return 'Email này đã được đăng ký cho một tài khoản khác.';
        case 'invalid-email':
          return 'Định dạng email không hợp lệ.';
        case 'weak-password':
          return 'Mật khẩu quá yếu, vui lòng chọn mật khẩu mạnh hơn.';
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-credential':
          return 'Email hoặc mật khẩu không chính xác.';
        case 'user-disabled':
          return 'Tài khoản này đã bị khóa.';
        case 'too-many-requests':
          return 'Quá nhiều yêu cầu. Vui lòng thử lại sau ít phút.';
        default:
          return 'Lỗi xác thực: ${e.message}';
      }
    }
    return 'Đã có lỗi xảy ra: $e';
  }

  Future<Map<String, dynamic>> sendPasswordResetEmail(String email) async {
    if (email.trim().isEmpty) {
      return {"success": false, "message": "Vui lòng nhập email."};
    }

    _isLoading = true;
    notifyListeners();

    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      _isLoading = false;
      notifyListeners();
      return {
        "success": true,
        "message": "Liên kết đặt lại mật khẩu đã được gửi đến email của bạn.",
      };
    } catch (e) {
      _isLoading = false;
      _errorMessage = _handleAuthError(e);
      notifyListeners();
      return {"success": false, "message": _errorMessage};
    }
  }

  Future<void> logout() async {
    await _auth.signOut();
    await _storage.delete(key: 'uid');
    _currentUser = null;
    notifyListeners();
  }
}
