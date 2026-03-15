import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:room_rental_app/screens/user/profile/favorites_screen.dart';
import 'package:room_rental_app/screens/user/roomate/my_roommate_posts_screen.dart';
import 'package:room_rental_app/screens/user/roomate/post_roommate_screen.dart';
import 'roommate_detail_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';

class RoommateScreen extends StatefulWidget {
  const RoommateScreen({super.key});

  @override
  State<RoommateScreen> createState() => _RoommateScreenState();
}

class _RoommateScreenState extends State<RoommateScreen> {
  String selectedProvince = 'Toàn quốc';
  String selectedDistrict = 'Tất cả';
  String selectedGender = 'Tất cả';

  final List<String> provinces = [
    'Toàn quốc',
    'Hà Nội',
    'TP. Hồ Chí Minh',
    'Đà Nẵng',
    'Nghệ An',
    'Hải Phòng',
    'Cần Thơ',
  ];
  final Map<String, List<String>> districtsMap = {
    'Hà Nội': [
      'Tất cả',
      'Ba Đình',
      'Cầu Giấy',
      'Đống Đa',
      'Hai Bà Trưng',
      'Hoàn Kiếm',
      'Thanh Xuân',
      'Long Biên',
      'Nam Từ Liêm',
      'Bắc Từ Liêm',
      'Hà Đông',
    ],
    'TP. Hồ Chí Minh': [
      'Tất cả',
      'Quận 1',
      'Quận 3',
      'Quận 4',
      'Quận 5',
      'Quận 7',
      'Quận 10',
      'Bình Thạnh',
      'Thủ Đức',
      'Gò Vấp',
      'Tân Bình',
      'Phú Nhuận',
    ],
    'Đà Nẵng': [
      'Tất cả',
      'Hải Châu',
      'Liên Chiểu',
      'Ngũ Hành Sơn',
      'Sơn Trà',
      'Thanh Khê',
      'Cẩm Lệ',
    ],
    'Nghệ An': [
      'Tất cả',
      'Thành phố Vinh',
      'Thị xã Cửa Lò',
      'Thị xã Thái Hòa',
      'Thị xã Hoàng Mai',
      'Huyện Nghi Lộc',
      'Huyện Diễn Châu',
      'Huyện Quỳnh Lưu',
      'Huyện Đô Lương',
      'Huyện Nghĩa Đàn',
    ],
    'Hải Phòng': ['Tất cả', 'Hồng Bàng', 'Lê Chân', 'Ngô Quyền'],
    'Cần Thơ': ['Tất cả', 'Ninh Kiều', 'Bình Thủy'],
  };

  String get currentUserId => FirebaseAuth.instance.currentUser?.uid ?? "";

  String formatCurrency(dynamic price) {
    if (price == null) return "Thỏa thuận";
    String priceStr = price.toString();
    if (priceStr.isEmpty) return "Thỏa thuận";
    try {
      double value = double.parse(priceStr);
      if (value >= 1000000) {
        return "${(value / 1000000).toStringAsFixed(1).replaceAll('.0', '')} Tr";
      } else if (value >= 1000) {
        return "${(value / 1000).toStringAsFixed(0)}k";
      }
      return NumberFormat("#,###", "vi_VN").format(value).replaceAll(',', '.') +
          " đ";
    } catch (e) {
      return priceStr;
    }
  }

  Stream<QuerySnapshot> _getFilteredStream() {
    Query query = FirebaseFirestore.instance.collection('roommate_posts');
    if (selectedProvince != 'Toàn quốc') {
      query = query.where('province', isEqualTo: selectedProvince);
    }
    if (selectedDistrict != 'Tất cả') {
      query = query.where('district', isEqualTo: selectedDistrict);
    }
    if (selectedGender != 'Tất cả') {
      query = query.where('gender', isEqualTo: selectedGender);
    }
    return query.snapshots();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text(
          'Tìm người ở ghép',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0.5,
        actions: [
          IconButton(
            icon: const Icon(Icons.favorite, color: Colors.redAccent),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const FavoritesScreen(),
                ),
              );
            },
            tooltip: "Bài đăng đã lưu",
          ),
          IconButton(
            icon: const Icon(Icons.manage_accounts, color: Colors.blue),
            onPressed: _navigateToMyPosts,
            tooltip: "Bài đăng của tôi",
          ),
        ],
      ),

      body: Column(
        children: [
          _buildAdvancedFilter(),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _getFilteredStream(),
              builder: (context, snapshot) {
                if (snapshot.hasError)
                  return Center(child: Text("Lỗi: ${snapshot.error}"));
                if (snapshot.connectionState == ConnectionState.waiting)
                  return const Center(child: CircularProgressIndicator());
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Text('Không có bài đăng nào phù hợp'),
                  );
                }

                List<QueryDocumentSnapshot> docs = snapshot.data!.docs;
                docs.sort((a, b) {
                  Timestamp t1 = a['createdAt'] ?? Timestamp.now();
                  Timestamp t2 = b['createdAt'] ?? Timestamp.now();
                  return t2.compareTo(t1);
                });

                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final data = docs[index].data() as Map<String, dynamic>;
                    data['id'] = docs[index].id;
                    return _buildRoommateCard(data);
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const PostRoommateScreen()),
        ),
        label: const Text(
          'Đăng tin ngay',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        icon: const Icon(Icons.add, color: Colors.white),
        backgroundColor: Colors.orange,
      ),
    );
  }

  Widget _buildRoommateCard(Map<String, dynamic> data) {
    final String ownerId = data['userId'] ?? '';
    final Map<String, dynamic> extraCosts = data['extraCosts'] ?? {};
    final List<dynamic> services = data['services'] ?? [];

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => RoommateDetailScreen(postData: data),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildUserHeader(ownerId, data['createdAt']),
            if (data['images'] != null && (data['images'] as List).isNotEmpty)
              ClipRRect(
                child: Image.network(
                  data['images'][0],
                  height: 200,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    data['title'] ?? '',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 10),

                  Row(
                    children: [
                      _buildTag(
                        Icons.monetization_on,
                        formatCurrency(data['price']),
                        Colors.green,
                      ),
                      const SizedBox(width: 8),
                      _buildTag(
                        Icons.straighten,
                        "${data['area'] ?? '0'} m²",
                        Colors.blue,
                      ),
                      const SizedBox(width: 8),
                      _buildTag(
                        Icons.wc,
                        data['gender'] ?? 'Tất cả',
                        Colors.purple,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  _buildTag(
                    Icons.location_on,
                    "${data['district']}, ${data['province']}",
                    Colors.red,
                  ),

                  if (extraCosts.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    const Text(
                      "Phí khác:",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: extraCosts.entries
                          .map(
                            (e) => _buildSmallTag(
                              "${e.key}: ${formatCurrency(e.value)}",
                              Colors.orange,
                            ),
                          )
                          .toList(),
                    ),
                  ],

                  if (services.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      children: services
                          .take(3)
                          .map(
                            (s) =>
                                _buildSmallTag(s.toString(), Colors.blueGrey),
                          )
                          .toList(),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUserHeader(String ownerId, dynamic createdAt) {
    String timeAgo = "Vừa xong";
    if (createdAt != null && createdAt is Timestamp) {
      timeAgo = DateFormat('dd/MM').format(createdAt.toDate());
    }

    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance.collection('users').doc(ownerId).get(),
      builder: (context, snapshot) {
        String name = "Người dùng";
        String? avatar;
        if (snapshot.hasData && snapshot.data!.exists) {
          final d = snapshot.data!.data() as Map<String, dynamic>;
          name = d['name'] ?? "Thành viên";
          avatar = d['avatar'] ?? d['photoUrl'];
        }
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
          leading: CircleAvatar(
            backgroundColor: Colors.orange.shade100,
            backgroundImage: avatar != null ? NetworkImage(avatar) : null,
            child: avatar == null
                ? const Icon(Icons.person, color: Colors.orange)
                : null,
          ),
          title: Text(
            name,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          subtitle: Text(
            "Đăng ngày: $timeAgo",
            style: const TextStyle(fontSize: 11),
          ),
          trailing: const Icon(Icons.more_vert, size: 20),
        );
      },
    );
  }

  Widget _buildTag(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSmallTag(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        border: Border.all(color: color.withOpacity(0.5)),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(label, style: TextStyle(fontSize: 10, color: color)),
    );
  }

  Widget _buildAdvancedFilter() {
    return Container(
      color: Colors.white,
      height: 60,
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          _buildFilterChip(
            icon: Icons.map,
            label: selectedProvince,
            onTap: () => _showFilterOptions('Tỉnh/Thành phố', provinces),
          ),
          _buildFilterChip(
            icon: Icons.location_city,
            label: selectedDistrict,
            onTap: selectedProvince == 'Toàn quốc'
                ? null
                : () => _showFilterOptions(
                    'Quận/Huyện',
                    districtsMap[selectedProvince] ?? ['Tất cả'],
                  ),
          ),
          _buildFilterChip(
            icon: Icons.wc,
            label: 'Giới tính: $selectedGender',
            onTap: () =>
                _showFilterOptions('Giới tính', ['Tất cả', 'Nam', 'Nữ']),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required IconData icon,
    required String label,
    VoidCallback? onTap,
  }) {
    bool isActive = label != 'Toàn quốc' && label != 'Tất cả';
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ActionChip(
        avatar: Icon(
          icon,
          size: 16,
          color: isActive ? Colors.orange : Colors.grey,
        ),
        label: Text(
          label,
          style: TextStyle(
            color: isActive ? Colors.orange : Colors.black87,
            fontSize: 13,
          ),
        ),
        backgroundColor: isActive
            ? Colors.orange.withOpacity(0.1)
            : Colors.grey[200],
        onPressed: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }

  void _showFilterOptions(String title, List<String> options) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.7,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: options
                    .map(
                      (opt) => ListTile(
                        title: Text(opt),
                        onTap: () {
                          setState(() {
                            if (title == 'Tỉnh/Thành phố') {
                              selectedProvince = opt;
                              selectedDistrict = 'Tất cả';
                            } else if (title == 'Quận/Huyện') {
                              selectedDistrict = opt;
                            } else if (title == 'Giới tính') {
                              selectedGender = opt;
                            }
                          });
                          Navigator.pop(context);
                        },
                      ),
                    )
                    .toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _navigateToMyPosts() => Navigator.push(
    context,
    MaterialPageRoute(builder: (context) => const MyRoommatePostsScreen()),
  );
}
