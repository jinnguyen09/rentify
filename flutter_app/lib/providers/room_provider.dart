import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/room.dart';
import '../models/hostel.dart';
import '../models/address.dart';

class RoomProvider with ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<List<Map<String, dynamic>>> getAvailableRoomPosts() {
    return _db
        .collection('posts') 
        .where('status', isEqualTo: 'available')
        .where('approvalStatus', isEqualTo: 'approved')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .asyncMap((querySnapshot) async {
      List<Map<String, dynamic>> result = [];

      for (var postDoc in querySnapshot.docs) {
        final data = postDoc.data();
        final postId = postDoc.id;

        final room = Room.fromMap({...data, 'id':postId}, postId);

        Hostel? hostel;
        Address? address;

        if (data['hostelId'] != null && (data['hostelId'] as String).isNotEmpty) {
          final hostelId = data['hostelId'] as String;
          final hostelDoc = await _db.collection('hostels').doc(hostelId).get();
          if (hostelDoc.exists) {
            hostel = Hostel.fromMap(hostelDoc.data()!, hostelId);

            if (hostel.addressId.isNotEmpty) {
              final addrDoc = await _db.collection('addresses').doc(hostel.addressId).get();
              if (addrDoc.exists) {
                address = Address.fromMap(addrDoc.data()!, addrDoc.id);
              }
            }
          }
        }

        result.add({
          'room': room,
          'hostel': hostel,
          'address': address,
        });
      }

      return result;
    });
  }
}