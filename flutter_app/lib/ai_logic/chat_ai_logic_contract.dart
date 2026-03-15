import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/contract.dart';

class ChatAiContractLogic {
  static bool isAskExpiredContract(String text) {
    final t = text.toLowerCase();
    return t.contains('hop dong da het han') ||
        t.contains('hop dong da qua han') ||
        t.contains('da het han hop dong');
  }

  static bool isAskNearExpiredContract(String text) {
    final t = text.toLowerCase();
    return t.contains('hop dong sap het han') ||
        t.contains('hop dong gan het han') ||
        t.contains('hop dong gan het han truoc 1 thang');
  }

  static bool isAskCanceledContract(String text) {
    final t = text.toLowerCase();
    return t.contains('hop dong da huy') ||
        t.contains('hop dong bi huy') ||
        t.contains('huy hop dong');
  }
  
  static bool isAskActiveContracts(String text) {
    final t = text.toLowerCase();
    return t.contains('hop dong dang hoat dong') ||
        t.contains('con bao nhieu hop dong dang hoat dong') ||
        t.contains('hop dong con hieu luc');
  }

  static Future<List<Contract>> _getMyContracts() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return [];

    final snap = await FirebaseFirestore.instance
        .collection('contracts')
        .where('landlordId', isEqualTo: user.uid)
        .get();

    return snap.docs
        .map((d) => Contract.fromMap(d.data(), d.id))
        .toList();
  }

  static Future<List<Contract>> getExpiredContracts() async {
    final contracts = await _getMyContracts();
    final now = DateTime.now();

    return contracts.where((c) {
      return c.status == 'active' && c.endDate.isBefore(now);
    }).toList();
  }

  static Future<List<Contract>> getNearExpiredContracts() async {
    final contracts = await _getMyContracts();
    final now = DateTime.now();
    final nextMonth = DateTime(now.year, now.month + 1, now.day);

    return contracts.where((c) {
      return c.status == 'active' &&
          c.endDate.isAfter(now) &&
          c.endDate.isBefore(nextMonth);
    }).toList();
  }

  static Future<List<Contract>> getCanceledContracts() async {
    final contracts = await _getMyContracts();
    return contracts.where((c) => c.status == 'canceled').toList();
  }

  static Future<List<Contract>> getActiveContracts() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return [];

    final snap = await FirebaseFirestore.instance
        .collection('contracts')
        .where('landlordId', isEqualTo: user.uid)
        .where('status', isEqualTo: 'active')
        .get();

    final now = DateTime.now();

    return snap.docs
        .map((d) => Contract.fromMap(d.data(), d.id))
        .where((c) => c.endDate.isAfter(now)) 
        .toList();
  }
}
