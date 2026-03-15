import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import '../models/room.dart';

class RoomSearchProvider with ChangeNotifier {
  Position? currentPosition;
  double searchRadius = 5000; 
  List<Room> roomsInRadius = [];
  bool isLoading = false;

  double? _priceMin;
  double? _priceMax;

  String? _selectedRoomType;

  Future<void> getCurrentLocation() async {
    isLoading = true;
    notifyListeners();

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) throw 'Vui lòng bật dịch vụ định vị';

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) throw 'Quyền định vị bị từ chối';
      }

      if (permission == LocationPermission.deniedForever) {
        throw 'Quyền định vị bị từ chối vĩnh viễn';
      }

      currentPosition = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 10,
        ),
      );

      await searchRoomsInRadius();
    } catch (e) {
      debugPrint('Lỗi lấy vị trí: $e');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> searchRoomsInRadius() async {
    if (currentPosition == null) return;

    roomsInRadius.clear();
    isLoading = true;
    notifyListeners();

    try {
      final snapshot = await FirebaseFirestore.instance.collection('posts').get();

      for (var doc in snapshot.docs) {
        final room = Room.fromMap(doc.data(), doc.id);
        if (room.location == null) continue;

        final distance = Geolocator.distanceBetween(
          currentPosition!.latitude,
          currentPosition!.longitude,
          room.location!.latitude,
          room.location!.longitude,
        );

        if (distance > searchRadius) continue;

        if (_priceMin != null && room.price < _priceMin!) continue;
        if (_priceMax != null && room.price > _priceMax!) continue;

        if (_selectedRoomType != null && 
            room.roomType.toLowerCase() != _selectedRoomType!.toLowerCase()) continue;

        roomsInRadius.add(room);
      }

      roomsInRadius.sort((a, b) {
        final distA = Geolocator.distanceBetween(
          currentPosition!.latitude,
          currentPosition!.longitude,
          a.location!.latitude,
          a.location!.longitude,
        );
        final distB = Geolocator.distanceBetween(
          currentPosition!.latitude,
          currentPosition!.longitude,
          b.location!.latitude,
          b.location!.longitude,
        );
        return distA.compareTo(distB);
      });
    } catch (e) {
      debugPrint('Lỗi tìm phòng: $e');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  void updateRadius(double newRadius) {
    searchRadius = newRadius;
    if (currentPosition != null) {
      searchRoomsInRadius();
    }
  }

  void setPriceFilter(double? min, double? max) {
    _priceMin = min;
    _priceMax = max;
    if (currentPosition != null) {
      searchRoomsInRadius();
    }
  }

  void setRoomTypeFilter(String? type) {
    _selectedRoomType = type;
    if (currentPosition != null) {
      searchRoomsInRadius();
    }
  }

  void clearFilters() {
    _priceMin = null;
    _priceMax = null;
    _selectedRoomType = null;
    if (currentPosition != null) {
      searchRoomsInRadius();
    }
  }

  bool get hasFilters => _priceMin != null || _priceMax != null || _selectedRoomType != null;
  String get priceFilterText {
    if (_priceMin == null && _priceMax == null) return 'Tất cả giá';
    if (_priceMin == null) return 'Dưới ${_formatPrice(_priceMax!)}';
    if (_priceMax == null) return 'Trên ${_formatPrice(_priceMin!)}';
    return '${_formatPrice(_priceMin!)} - ${_formatPrice(_priceMax!)}';
  }

  String get roomTypeFilterText => _selectedRoomType ?? 'Tất cả loại phòng';

  String _formatPrice(double price) {
    if (price >= 1000000) {
      return '${(price / 1000000).toStringAsFixed(1)}tr';
    }
    return '${(price / 1000).toInt()}k';
  }
}