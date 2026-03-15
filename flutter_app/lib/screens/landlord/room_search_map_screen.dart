import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' as latlng;
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:intl/intl.dart';
import 'package:room_rental_app/screens/room_detail_screen.dart';

import '../../providers/room_search_provider.dart';
import '../../models/room.dart';

class RoomSearchMapScreen extends StatefulWidget {
  const RoomSearchMapScreen({super.key});

  @override
  State<RoomSearchMapScreen> createState() => _RoomSearchMapScreenState();
}

class _RoomSearchMapScreenState extends State<RoomSearchMapScreen> {
  final _searchController = TextEditingController();
  final currency = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');
  final MapController _mapController = MapController();

  Room? _selectedRoom;

  String? _tempPriceRange;
  String? _tempRoomType;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onMapTap(latlng.LatLng tap, List<Room> rooms) {
    const double maxDistanceMeter = 80;
    Room? nearest;
    double minDistance = double.infinity;

    for (final room in rooms) {
      if (room.location == null) continue;

      final distance = Geolocator.distanceBetween(
        tap.latitude,
        tap.longitude,
        room.location!.latitude,
        room.location!.longitude,
      );

      if (distance < maxDistanceMeter && distance < minDistance) {
        minDistance = distance;
        nearest = room;
      }
    }

    setState(() {
      _selectedRoom = nearest;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<RoomSearchProvider>(
      builder: (context, provider, child) {
        return Scaffold(
          body: Stack(
            children: [
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: const latlng.LatLng(21.0285, 105.8542),
                  initialZoom: 12,
                  onTap: (tapPosition, latLng) {
                    _onMapTap(latLng, provider.roomsInRadius);
                  },
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.room_rental_app',
                  ),
                  MarkerLayer(markers: _getRoomMarkers(provider.roomsInRadius)),
                  if (provider.currentPosition != null)
                    CircleLayer(
                      circles: [
                        CircleMarker(
                          point: latlng.LatLng(
                            provider.currentPosition!.latitude,
                            provider.currentPosition!.longitude,
                          ),
                          radius: provider.searchRadius,
                          useRadiusInMeter: true,
                          color: Colors.green.withValues(alpha: 0.2),
                          borderColor: Colors.green,
                          borderStrokeWidth: 3,
                        ),
                      ],
                    ),
                ],
              ),

              if (provider.isLoading)
                const Center(
                  child: CircularProgressIndicator(color: Colors.orange),
                ),

              if (!provider.isLoading &&
                  provider.roomsInRadius.isEmpty &&
                  provider.currentPosition != null)
                Center(
                  child: Card(
                    elevation: 8,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Padding(
                      padding: EdgeInsets.all(20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.search_off, size: 50, color: Colors.grey),
                          SizedBox(height: 12),
                          Text(
                            'Không tìm thấy phòng nào',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'Thử mở rộng khu vực hoặc thay đổi bộ lọc',
                            style: TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              Positioned(
                top: 40,
                left: 16,
                right: 16,
                child: Card(
                  elevation: 8,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Tìm tỉnh/thành phố...',
                      border: InputBorder.none,
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () => _searchController.clear(),
                            )
                          : null,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 16,
                      ),
                    ),
                    onSubmitted: (_) => _confirmSearch(provider),
                  ),
                ),
              ),

              Positioned(
                top: 100,
                left: 16,
                right: 16,
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.tune, size: 20),
                            label: Text(
                              _tempPriceRange == null
                                  ? 'Khoảng giá'
                                  : _getPriceLabel(_tempPriceRange!),
                              style: const TextStyle(fontSize: 14),
                            ),
                            onPressed: _showPriceFilterDialog,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.home, size: 20),
                            label: Text(
                              _tempRoomType ?? 'Loại phòng',
                              style: const TextStyle(fontSize: 14),
                            ),
                            onPressed: _showRoomTypeFilterDialog,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.search, color: Colors.white),
                        label: const Text(
                          'Xác nhận tìm kiếm',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(30),
                          ),
                        ),
                        onPressed: () => _confirmSearch(provider),
                      ),
                    ),
                  ],
                ),
              ),

              if (_selectedRoom != null)
                Positioned(
                  bottom: 20,
                  left: 16,
                  right: 16,
                  child: _buildRoomDetailCard(_selectedRoom!),
                ),

              Positioned(
                bottom: _selectedRoom != null ? 200 : 20,
                right: 16,
                child: FloatingActionButton(
                  backgroundColor: Colors.orange,
                  onPressed: () async {
                    await provider.getCurrentLocation();
                    if (provider.currentPosition != null) {
                      _mapController.move(
                        latlng.LatLng(
                          provider.currentPosition!.latitude,
                          provider.currentPosition!.longitude,
                        ),
                        15,
                      );
                    }
                  },
                  child: const Icon(Icons.my_location, color: Colors.white),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  List<Marker> _getRoomMarkers(List<Room> rooms) {
    List<Marker> markers = [];

    for (var room in rooms) {
      if (room.location == null) continue;

      final priceText = _formatShortPrice(room.price);

      markers.add(
        Marker(
          point: latlng.LatLng(
            room.location!.latitude,
            room.location!.longitude,
          ),
          width: 100,
          height: 100,
          child: AbsorbPointer(
            absorbing: false,
            child: InkWell(
              onTap: () {
                setState(() {
                  _selectedRoom = room;
                });

                _mapController.move(
                  latlng.LatLng(
                    room.location!.latitude,
                    room.location!.longitude,
                  ),
                  16,
                );
              },

              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Icon(Icons.location_on, color: Colors.red, size: 50),
                  Positioned(
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: const [
                          BoxShadow(color: Colors.black26, blurRadius: 6),
                        ],
                      ),
                      child: Text(
                        priceText,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.orange,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return markers;
  }

  String _formatShortPrice(double price) {
    if (price >= 1000000) {
      final m = price / 1000000;
      return m % 1 == 0 ? '${m.toInt()}tr' : '${m.toStringAsFixed(1)}tr';
    }
    return '${(price / 1000).toInt()}k';
  }

  String _getPriceLabel(String range) {
    switch (range) {
      case 'duoi-2tr':
        return 'Dưới 2 triệu';
      case '2-4tr':
        return '2 - 4 triệu';
      case 'tren-4tr':
        return 'Trên 4 triệu';
      default:
        return 'Khoảng giá';
    }
  }

  Widget _buildRoomDetailCard(Room room) {
    final firstImage = room.images.isNotEmpty ? room.images.first : null;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                RoomDetailScreen(room: room.toMap(), roomId: room.id),
          ),
        );
      },
      child: Card(
        elevation: 12,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: firstImage != null
                    ? Image.network(
                        firstImage,
                        width: 110,
                        height: 110,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          width: 110,
                          height: 110,
                          color: Colors.grey[300],
                          child: const Icon(Icons.home, size: 50),
                        ),
                      )
                    : Container(
                        width: 110,
                        height: 110,
                        color: Colors.grey[300],
                        child: const Icon(Icons.home, size: 50),
                      ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      room.title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${currency.format(room.price)}đ/tháng',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.orange,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on,
                          size: 16,
                          color: Colors.grey,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            room.address,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.grey,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.meeting_room,
                          size: 16,
                          color: Colors.green,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Còn trống: ${room.capacity - room.currentResidents} chỗ',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.green,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(Icons.favorite_border, size: 28, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmSearch(RoomSearchProvider provider) async {
    final query = _searchController.text.trim();
    Position? searchPosition = provider.currentPosition;

    if (query.isNotEmpty) {
      try {
        final locations = await locationFromAddress(query);
        if (locations.isNotEmpty) {
          final loc = locations.first;
          searchPosition = Position(
            latitude: loc.latitude,
            longitude: loc.longitude,
            timestamp: DateTime.now(),
            accuracy: 0,
            altitude: 0,
            heading: 0,
            speed: 0,
            speedAccuracy: 0,
            altitudeAccuracy: 0,
            headingAccuracy: 0,
          );
          _mapController.move(latlng.LatLng(loc.latitude, loc.longitude), 14);
        }
      } catch (e) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Không tìm thấy: $query')));
        return;
      }
    }

    if (searchPosition == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng chọn vị trí tìm kiếm')),
      );
      return;
    }

    if (_tempPriceRange != null) {
      switch (_tempPriceRange) {
        case 'duoi-2tr':
          provider.setPriceFilter(null, 2000000);
          break;
        case '2-4tr':
          provider.setPriceFilter(2000000, 4000000);
          break;
        case 'tren-4tr':
          provider.setPriceFilter(4000000, null);
          break;
      }
    } else {
      provider.setPriceFilter(null, null);
    }

    provider.setRoomTypeFilter(_tempRoomType);

    provider.currentPosition = searchPosition;
    await provider.searchRoomsInRadius();
  }

  void _showPriceFilterDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Chọn khoảng giá'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _priceOption('Tất cả giá', null),
            _priceOption('Dưới 2 triệu', 'duoi-2tr'),
            _priceOption('2 - 4 triệu', '2-4tr'),
            _priceOption('Trên 4 triệu', 'tren-4tr'),
          ],
        ),
      ),
    );
  }

  Widget _priceOption(String label, String? value) {
    final isSelected = _tempPriceRange == value;
    return ListTile(
      title: Text(label),
      trailing: isSelected
          ? const Icon(Icons.check, color: Colors.orange)
          : null,
      onTap: () {
        setState(() => _tempPriceRange = value);
        Navigator.pop(context);
      },
    );
  }

  void _showRoomTypeFilterDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Chọn loại phòng'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _roomTypeOption('Tất cả loại', null),
            _roomTypeOption('Phòng thường', 'thuong'),
            _roomTypeOption('Studio', 'studio'),
            _roomTypeOption('Ghép', 'ghep'),
          ],
        ),
      ),
    );
  }

  Widget _roomTypeOption(String label, String? value) {
    final isSelected = _tempRoomType == value;
    return ListTile(
      title: Text(label),
      trailing: isSelected
          ? const Icon(Icons.check, color: Colors.orange)
          : null,
      onTap: () {
        setState(() => _tempRoomType = value);
        Navigator.pop(context);
      },
    );
  }
}

