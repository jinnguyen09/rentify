import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ChatAiLogic {
  static bool isAskTotalRooms(String text) {
    final t = text.toLowerCase();
    return t.contains("tong so phong") ||
        t.contains("bao nhieu phong") ||
        t.contains("co bao nhieu phong");
  }

  static bool isAskAvailableRooms(String text) {
    final t = text.toLowerCase();
    return t.contains("phong con trong") ||
        t.contains("phong chua thue") ||
        t.contains("con bao nhieu phong trong");
  }

  static bool isAskRentedRoom(String text) {
    final t = text.toLowerCase();
    return t.contains("phong da thue") ||
        t.contains("da thue");
  }

  static bool isAskMaintainRoom(String text) {
    final t = text.toLowerCase();
    return t.contains("phong dang bao tri") ||
        t.contains("phong dang sua chua");
  }

  static bool isAskApprovedRooms(String text) {
  final t = text.toLowerCase();
  return t.contains("phong da duyet") ||
      t.contains("phong duoc duyet") ||
      t.contains("da phe duyet");
  }

  static bool isAskPendingRooms(String text) {
    final t = text.toLowerCase();
    return t.contains("phong chua duyet") ||
        t.contains("dang cho duyet") ||
        t.contains("chua duoc duyet");
  }

  static bool isAskRejectedRooms(String text) {
    final t = text.toLowerCase();
    return t.contains("phong bi tu choi") ||
        t.contains("khong duoc duyet") ||
        t.contains("bi tu choi");
  }

  static Future<QuerySnapshot<Map<String, dynamic>>> _getMyPosts() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw Exception("User not logged in");
    }

    return FirebaseFirestore.instance
        .collection("posts")
        .where("ownerId", isEqualTo: user.uid)
        .get();
  }

  static Future<List<Map<String, dynamic>>> getCheapestRooms() async {
    final snap = await _getMyPosts();

    final rooms = snap.docs
        .where((d) => (d.data()["price"] ?? 0) > 0)
        .toList();

    rooms.sort(
      (a, b) => (a["price"] as num).compareTo(b["price"] as num),
    );

    return rooms.take(5).map((d) {
      final data = d.data();
      return {
        "id": d.id,
        "title": data["title"] ?? "Không tên",
        "price": data["price"] ?? 0,
        "status": data["status"] ?? "unknown",
        "description": data["description"] ?? "",
      };
    }).toList();
  }

  static Future<List<Map<String, dynamic>>> getExpensiveRooms() async {
    final snap = await _getMyPosts();

    final rooms = snap.docs
        .where((d) => (d.data()["price"] ?? 0) > 0)
        .toList();

    rooms.sort(
      (a, b) => (b["price"] as num).compareTo(a["price"] as num),
    );

    return rooms.take(5).map((d) {
      final data = d.data();
      return {
        "id": d.id,
        "title": data["title"] ?? "Không tên",
        "price": data["price"] ?? 0,
        "status": data["status"] ?? "unknown",
        "description": data["description"] ?? "",
      };
    }).toList();
  }

  static Future<int> countTotalRooms() async {
    final snap = await _getMyPosts();
    return snap.size;
  }

  static Future<int> countAvailableRooms() async {
    final snap = await _getMyPosts();

    return snap.docs.where((d) {
      final data = d.data();
      final capacity = data["capacity"] ?? 0;
      final current = data["currentResidents"] ?? 0;
      return current < capacity;
    }).length;
  }

  static Future<int> countRentedRooms() async {
    final snap = await _getMyPosts();

    return snap.docs.where((d) {
      final data = d.data();
      final capacity = data["capacity"] ?? 0;
      final current = data["currentResidents"] ?? 0;
      return current >= capacity;
    }).length;
  }

  static Future<int> countMaintainRooms() async {
    final snap = await _getMyPosts();

    return snap.docs.where((d) {
      return d.data()["status"] == "maintain";
    }).length;
  }

  static Future<int> countRoomsByApproval(String status) async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return 0;

  final snap = await FirebaseFirestore.instance
      .collection("posts")
      .where("ownerId", isEqualTo: user.uid)
      .where("approvalStatus", isEqualTo: status)
      .get();

  return snap.size;
}

}
