import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/invoice.dart';

class ChatAiInvoiceLogic {

  static bool isAskOverdueInvoices(String text) {
    final t = text.toLowerCase();
    return t.contains('hoa don da qua han') ||
        t.contains('hoa don cham tien') ||
        t.contains('hoa don chua nop tien');
  }

  static bool isAskUpcomingInvoices(String text) {
    final t = text.toLowerCase();
    return t.contains('hoa don gan den han') ||
        t.contains('hoa don sap den han') ||
        t.contains('hoa don truoc han');
  }

  static bool isAskPaidInvoicesThisMonth(String text) {
    final t = text.toLowerCase();
    return t.contains('hoa don da nop tien') ||
        t.contains('hoa don da dong tien') ||
        t.contains('hoa don da thu tien');
  }

  static Future<List<Invoice>> _getMyInvoices() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return [];

    final snap = await FirebaseFirestore.instance
        .collection('invoices')
        .where('landlordId', isEqualTo: user.uid)
        .get();

    return snap.docs
        .map((d) => Invoice.fromMap(d.data(), d.id))
        .toList();
  }

  static Future<List<Invoice>> getOverdueInvoices() async {
    final invoices = await _getMyInvoices();
    final now = DateTime.now();

    return invoices.where((i) {
      return i.status != 'paid' && i.dueDate.isBefore(now);
    }).toList();
  }

  static Future<List<Invoice>> getUpcomingInvoices() async {
    final invoices = await _getMyInvoices();
    final now = DateTime.now();
    final limit = now.add(const Duration(days: 3));

    return invoices.where((i) {
      return i.status == 'pending' &&
          i.dueDate.isAfter(now) &&
          i.dueDate.isBefore(limit);
    }).toList();
  }

  static Future<List<Invoice>> getPaidInvoicesThisMonth() async {
    final invoices = await _getMyInvoices();
    final now = DateTime.now();

    return invoices.where((i) {
      return i.status == 'paid' &&
          i.dueMonth.year == now.year &&
          i.dueMonth.month == now.month;
    }).toList();
  }
}
