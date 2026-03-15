import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/payment_info.dart';

class PaymentProvider with ChangeNotifier {
  PaymentInfo? _currentPaymentInfo;
  PaymentInfo? get currentPaymentInfo => _currentPaymentInfo;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  Future<PaymentInfo?> createPaymentInfo({
    required String landlordId,
    required double amount,
    required String content,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final landlordDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(landlordId)
          .get();

      if (!landlordDoc.exists) {
        throw 'Không tìm thấy thông tin chủ trọ';
      }

      final data = landlordDoc.data()!;
      if (data['bankAccountNo'] == null || data['bankAccountNo'].toString().isEmpty) {
        throw 'Chủ trọ chưa cập nhật số tài khoản ngân hàng';
      }

      _currentPaymentInfo = PaymentInfo.fromLandlord(
        landlordData: data,
        amount: amount,
        content: content,
      );

      _isLoading = false;
      notifyListeners();
      return _currentPaymentInfo;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }
}