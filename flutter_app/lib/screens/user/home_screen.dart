import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:room_rental_app/models/address.dart';
import 'package:room_rental_app/models/room.dart';
import 'package:room_rental_app/providers/notification_provider.dart';
import 'package:room_rental_app/providers/room_provider.dart';
import 'package:room_rental_app/screens/landlord/notification_screen.dart';
import 'package:room_rental_app/screens/room_detail_screen.dart';
import 'package:room_rental_app/screens/user/discount_room/hot_deals_screen.dart';
import 'package:room_rental_app/screens/user/market/market_screen.dart';
import 'package:room_rental_app/screens/user/roomate/roommate_screen.dart';
import 'package:room_rental_app/ui/components/feature_button.dart';
import 'package:room_rental_app/screens/utilities/Expense_Screen.dart';
import 'package:room_rental_app/ui/components/room_post_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchKeyword = '';

  RangeValues _priceRange = const RangeValues(0, 3000000);
  RangeValues _areaRange = const RangeValues(0, 50);
  int _minCapacity = 0;

  final Map<String, List<String>> _provinces = {
    'Nghệ An': ['Vinh', 'Cửa Lò', 'Diễn Châu'],
    'Hà Nội': ['Ba Đình', 'Hoàn Kiếm', 'Tây Hồ'],
  };
  final Map<String, List<String>> _districts = {
    'Vinh': ['Phường 1', 'Phường 2', 'Phường Bến Thủy'],
    'Cửa Lò': ['Thị xã 1', 'Thị xã 2'],
  };

  Widget _buildNotificationIcon(BuildContext context) {
    return Consumer<AppNotification>(
      builder: (context, provider, _) {
        return IconButton(
          icon: const Icon(
            Icons.notifications_none_outlined,
            size: 28,
            color: Colors.white,
          ),
          onPressed: () {
            _showNotificationPreview(context, provider);
          },
        );
      },
    );
  }

  void _showNotificationPreview(
    BuildContext context,
    AppNotification provider,
  ) {
    final recent = provider.notifications.take(3).toList();

    if (recent.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Chưa có thông báo mới')));
      return;
    }

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Thông báo mới',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),

              ...recent.map((noti) {
                return ListTile(
                  leading: const Icon(Icons.notifications),
                  title: Text(noti.title),
                  subtitle: Text(
                    noti.content,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onTap: () async {
                    Navigator.pop(context);
                    if (!noti.isRead) {
                      await provider.markAsRead(noti.id);
                    }
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const NotificationScreen(),
                      ),
                    );
                  },
                );
              }),

              const Divider(),
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const NotificationScreen(),
                    ),
                  );
                },
                child: const Text('Xem tất cả'),
              ),
            ],
          ),
        );
      },
    );
  }

  String? _selectedProvince;
  String? _selectedDistrict;
  String? _selectedWard;

  final List<String> _amenities = ['WiFi', 'Điều hoà', 'Nóng lạnh', 'Máy giặt'];
  final Set<String> _selectedAmenities = {};

  String _sortBy = 'Mặc định';

  RangeValues _tempPriceRange = const RangeValues(0, 3000000);
  RangeValues _tempAreaRange = const RangeValues(0, 50);
  int _tempMinCapacity = 0;
  String? _tempSelectedProvince;
  String? _tempSelectedDistrict;
  String? _tempSelectedWard;
  Set<String> _tempSelectedAmenities = {};
  String _tempSortBy = 'Mặc định';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Map<String, dynamic> _convertMap(dynamic data) {
    if (data is! Map<String, dynamic>) return {};
    final result = <String, dynamic>{};
    data.forEach((key, value) {
      if (value is Timestamp) {
        result[key] = value.toDate().toIso8601String();
      } else if (value is List) {
        result[key] = value.map((e) {
          if (e is Timestamp) return e.toDate().toIso8601String();
          return e.toString();
        }).toList();
      } else {
        result[key] = value;
      }
    });
    return result;
  }

  void _openFilterSheet(BuildContext context) {
    _tempPriceRange = _priceRange;
    _tempAreaRange = _areaRange;
    _tempMinCapacity = _minCapacity;
    _tempSelectedProvince = _selectedProvince;
    _tempSelectedDistrict = _selectedDistrict;
    _tempSelectedWard = _selectedWard;
    _tempSelectedAmenities = Set.from(_selectedAmenities);
    _tempSortBy = _sortBy;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            void onProvinceChanged(String? p) {
              setModalState(() {
                _tempSelectedProvince = p;
                _tempSelectedDistrict = null;
                _tempSelectedWard = null;
              });
            }

            void onDistrictChanged(String? d) {
              setModalState(() {
                _tempSelectedDistrict = d;
                _tempSelectedWard = null;
              });
            }

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Container(
                height: MediaQuery.of(context).size.height * 0.85,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Bộ lọc nâng cao',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Khoảng giá (đ/tháng)',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            RangeSlider(
                              values: _tempPriceRange,
                              min: 0,
                              max: 5000000,
                              divisions: 50,
                              labels: RangeLabels(
                                _tempPriceRange.start.toInt().toString(),
                                _tempPriceRange.end.toInt().toString(),
                              ),
                              onChanged: (v) =>
                                  setModalState(() => _tempPriceRange = v),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Diện tích (m²)',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            RangeSlider(
                              values: _tempAreaRange,
                              min: 0,
                              max: 200,
                              divisions: 40,
                              labels: RangeLabels(
                                _tempAreaRange.start.toInt().toString(),
                                _tempAreaRange.end.toInt().toString(),
                              ),
                              onChanged: (v) =>
                                  setModalState(() => _tempAreaRange = v),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                const Text(
                                  'Số người tối thiểu:',
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(width: 12),
                                DropdownButton<int>(
                                  value: _tempMinCapacity,
                                  items: List.generate(6, (i) => i).map((v) {
                                    return DropdownMenuItem(
                                      value: v,
                                      child: Text(
                                        v == 0 ? 'Không chọn' : v.toString(),
                                      ),
                                    );
                                  }).toList(),
                                  onChanged: (v) => setModalState(
                                    () => _tempMinCapacity = v ?? 0,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Tỉnh / Thành',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: DropdownButtonFormField<String>(
                                    isDense: true,
                                    value: _tempSelectedProvince,
                                    decoration: InputDecoration(
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    items: _provinces.keys
                                        .map(
                                          (p) => DropdownMenuItem(
                                            value: p,
                                            child: Text(p),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: onProvinceChanged,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: DropdownButtonFormField<String>(
                                    isDense: true,
                                    value: _tempSelectedDistrict,
                                    decoration: InputDecoration(
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                    items:
                                        (_tempSelectedProvince != null
                                                ? _provinces[_tempSelectedProvince!] ??
                                                      []
                                                : [])
                                            .map<DropdownMenuItem<String>>(
                                              (d) => DropdownMenuItem<String>(
                                                value: d,
                                                child: Text(d),
                                              ),
                                            )
                                            .toList(),
                                    onChanged: onDistrictChanged,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            DropdownButtonFormField<String>(
                              value: _tempSelectedWard,
                              decoration: InputDecoration(
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              items:
                                  (_tempSelectedDistrict != null
                                          ? _districts[_tempSelectedDistrict!] ??
                                                []
                                          : [])
                                      .map<DropdownMenuItem<String>>(
                                        (w) => DropdownMenuItem<String>(
                                          value: w,
                                          child: Text(w),
                                        ),
                                      )
                                      .toList(),
                              onChanged: (v) =>
                                  setModalState(() => _tempSelectedWard = v),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'Tiện ích',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: _amenities.map((a) {
                                final selected = _tempSelectedAmenities
                                    .contains(a);
                                return FilterChip(
                                  label: Text(a),
                                  selected: selected,
                                  onSelected: (v) {
                                    setModalState(() {
                                      if (v)
                                        _tempSelectedAmenities.add(a);
                                      else
                                        _tempSelectedAmenities.remove(a);
                                    });
                                  },
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'Sắp xếp',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            DropdownButtonFormField<String>(
                              value: _tempSortBy,
                              items:
                                  [
                                        'Mặc định',
                                        'Giá: Thấp → Cao',
                                        'Giá: Cao → Thấp',
                                        'Diện tích: Lớn → Nhỏ',
                                      ]
                                      .map(
                                        (s) => DropdownMenuItem(
                                          value: s,
                                          child: Text(s),
                                        ),
                                      )
                                      .toList(),
                              onChanged: (v) => setModalState(
                                () => _tempSortBy = v ?? 'Mặc định',
                              ),
                              decoration: InputDecoration(
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),
                          ],
                        ),
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton(
                          onPressed: () {
                            setModalState(() {
                              _tempPriceRange = const RangeValues(0, 3000000);
                              _tempAreaRange = const RangeValues(0, 50);
                              _tempMinCapacity = 0;
                              _tempSelectedProvince = null;
                              _tempSelectedDistrict = null;
                              _tempSelectedWard = null;
                              _tempSelectedAmenities.clear();
                              _tempSortBy = 'Mặc định';
                            });
                          },
                          child: const Text(
                            'Đặt lại',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          onPressed: () {
                            setState(() {
                              _priceRange = _tempPriceRange;
                              _areaRange = _tempAreaRange;
                              _minCapacity = _tempMinCapacity;
                              _selectedProvince = _tempSelectedProvince;
                              _selectedDistrict = _tempSelectedDistrict;
                              _selectedWard = _tempSelectedWard;
                              _selectedAmenities.clear();
                              _selectedAmenities.addAll(_tempSelectedAmenities);
                              _sortBy = _tempSortBy;
                            });
                            Navigator.of(context).pop();
                          },
                          child: const Text(
                            'Áp dụng',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  bool _postMatchesFilters(dynamic room, Map<String, dynamic>? addr) {
    if (_searchKeyword.isNotEmpty) {
      final title = room.title?.toLowerCase() ?? '';
      if (!title.contains(_searchKeyword.toLowerCase())) return false;
    }

    double price = 0;
    double area = 0;
    int capacity = 0;

    try {
      final p = room.price;
      if (p is int) price = p.toDouble();
      if (p is double) price = p;
    } catch (_) {}

    try {
      final a = room.area;
      if (a is int) area = a.toDouble();
      if (a is double) area = a;
    } catch (_) {}

    try {
      final c = room.capacity;
      if (c is int) capacity = c;
      if (c is double) capacity = c.toInt();
    } catch (_) {}

    if (price < _priceRange.start || price > _priceRange.end) return false;
    if (area < _areaRange.start || area > _areaRange.end) return false;
    if (_minCapacity > 0 && capacity < _minCapacity) return false;

    if (_selectedProvince != null) {
      if (addr == null) return false;
      final city = addr['city'] ?? addr['province'] ?? '';
      if (city != _selectedProvince) return false;
      if (_selectedDistrict != null) {
        final district = addr['district'] ?? addr['city'] ?? '';
        if (district != _selectedDistrict) return false;
      }
      if (_selectedWard != null) {
        final ward = addr['ward'] ?? '';
        if (ward != _selectedWard) return false;
      }
    }

    if (_selectedAmenities.isNotEmpty) {
      try {
        final roomAmenities = List<String>.from(room.amenities ?? []);
        if (!_selectedAmenities.every((a) => roomAmenities.contains(a)))
          return false;
      } catch (_) {
        return false;
      }
    }
    return true;
  }

  List filteredAndSorted(List<Map<String, dynamic>> posts) {
    var list = posts.where((post) {
      return _postMatchesFilters(post['room'], post['address']);
    }).toList();

    if (_sortBy == 'Giá: Thấp → Cao') {
      list.sort(
        (a, b) => (a['room'].price ?? 0).compareTo(b['room'].price ?? 0),
      );
    } else if (_sortBy == 'Giá: Cao → Thấp') {
      list.sort(
        (a, b) => (b['room'].price ?? 0).compareTo(a['room'].price ?? 0),
      );
    } else if (_sortBy == 'Diện tích: Lớn → Nhỏ') {
      list.sort((a, b) => (b['room'].area ?? 0).compareTo(a['room'].area ?? 0));
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    const titleStyle = TextStyle(fontSize: 18, fontWeight: FontWeight.w700);

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 12),
                Container(
                  height: 160,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    image: const DecorationImage(
                      image: NetworkImage(
                        'https://images.unsplash.com/photo-1560448204-e02f11c3d0e2?q=80&w=1000',
                      ),
                      fit: BoxFit.cover,
                    ),
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Colors.black54],
                      ),
                    ),
                    padding: const EdgeInsets.all(16),
                    alignment: Alignment.bottomLeft,
                    child: const Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Rentify ĐỒNG HÀNH CÙNG BẠN',
                          style: TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Tặng ngay 50K',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Khi thuê phòng qua App Rentify',
                          style: TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: const [
                            BoxShadow(
                              color: Colors.black12,
                              blurRadius: 6,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: TextField(
                          controller: _searchController,
                          decoration: const InputDecoration(
                            hintText: 'Tìm kiếm tin đăng...',
                            border: InputBorder.none,
                            icon: Icon(Icons.search, color: Colors.grey),
                          ),
                          onChanged: (value) {
                            setState(() => _searchKeyword = value);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    InkWell(
                      onTap: () => _openFilterSheet(context),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: const [
                            BoxShadow(
                              color: Colors.black12,
                              blurRadius: 6,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.filter_list,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const HotDealsScreen(),
                        ),
                      ),
                      child: const FeatureButton(
                        icon: Icons.local_offer,
                        label: 'Săn phòng\ngiảm giá',
                        color: Colors.red,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ExpenseScreen(),
                        ),
                      ),
                      child: const FeatureButton(
                        icon: Icons.account_balance_wallet,
                        label: 'Quản lý\nchi tiêu',
                        color: Colors.green,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const RoommateScreen(),
                        ),
                      ),
                      child: const FeatureButton(
                        icon: Icons.people,
                        label: 'Tìm ở ghép',
                        color: Colors.blue,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const MarketScreen(),
                        ),
                      ),
                      child: const FeatureButton(
                        icon: Icons.chair,
                        label: 'Chợ thanh lý',
                        color: Colors.orange,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    const Icon(
                      Icons.apartment,
                      color: Color.fromARGB(255, 134, 95, 36),
                      size: 24,
                    ),
                    const SizedBox(width: 8),
                    const Text('Đối tác Rentify', style: titleStyle),
                    const Spacer(),
                    TextButton(
                      onPressed: () {},
                      child: const Text(
                        'Xem thêm',
                        style: TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                StreamBuilder<List<Map<String, dynamic>>>(
                  stream: Provider.of<RoomProvider>(
                    context,
                    listen: false,
                  ).getAvailableRoomPosts(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError)
                      return Center(child: Text('Lỗi: ${snapshot.error}'));
                    if (snapshot.connectionState == ConnectionState.waiting)
                      return const Center(child: CircularProgressIndicator());
                    if (!snapshot.hasData || snapshot.data!.isEmpty) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(32),
                          child: Text(
                            'Chưa có phòng trống nào',
                            style: TextStyle(fontSize: 16),
                          ),
                        ),
                      );
                    }

                    final posts = snapshot.data!;

                    return ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: EdgeInsets.zero,
                      itemCount: posts.length,
                      itemBuilder: (context, index) {
                        final post = posts[index];
                        final room = post['room'] as Room;
                        final Address? address = post['address'];

                        final String district = address?.city ?? '';

                        final String imageUrl = room.images.isNotEmpty
                            ? room.images.first
                            : 'https://via.placeholder.com/300x200';
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => RoomDetailScreen(
                                    room: room.toMap(),
                                    roomId: room.id,
                                  ),
                                ),
                              );
                            },
                            child: RoomPostCard(
                              title: '${room.title} - P.${room.roomNumber}',
                              price:
                                  '${room.price.toInt().toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}đ/tháng',
                              address: room.address.isEmpty ? '' : room.address,
                              availableRooms:
                                  room.capacity - room.currentResidents > 0
                                  ? 1
                                  : 0,
                              district: district,
                              imageUrl: imageUrl,
                              isTrusted: true,
                              ownerName: 'Bạn',
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),

                const SizedBox(height: 80),

                Positioned(
                  top: 12,
                  right: 16,
                  child: _buildNotificationIcon(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
