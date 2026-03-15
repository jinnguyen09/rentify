import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:room_rental_app/models/room.dart';
import 'package:room_rental_app/models/address.dart';
import 'package:room_rental_app/providers/room_provider.dart';
import 'package:room_rental_app/ai/chat_ai_screen.dart';
import 'package:room_rental_app/screens/landlord/create_contract_screen.dart';
import 'package:room_rental_app/screens/landlord/create_hostel_screen.dart';
import 'package:room_rental_app/screens/landlord/create_invoice_screen.dart';
import 'package:room_rental_app/screens/landlord/create_room_screen.dart';
import 'package:room_rental_app/screens/landlord/my_contracts_screen.dart';
import 'package:room_rental_app/screens/landlord/my_hostels_screen.dart';
import 'package:room_rental_app/screens/landlord/my_invoice_screen.dart';
import 'package:room_rental_app/screens/landlord/my_rooms_screen.dart';
import 'package:room_rental_app/screens/landlord/notification_screen.dart';
import 'package:room_rental_app/screens/room_detail_screen.dart';
import 'package:room_rental_app/ui/components/area_card.dart';
import 'package:room_rental_app/ui/components/room_post_card.dart';
import 'package:room_rental_app/ui/components/search_bar.dart';
import 'package:room_rental_app/providers/notification_provider.dart';

class LandlordHomeScreen extends StatelessWidget {
  const LandlordHomeScreen({super.key});

  final List<Map<String, dynamic>> managementCreation = const [
    {'name': 'Tạo toà nhà', 'icon': Icons.apartment},
    {'name': 'Tạo phòng', 'icon': Icons.meeting_room},
    {'name': 'Tạo bài đăng', 'icon': Icons.post_add},
    {'name': 'Tạo hợp đồng', 'icon': Icons.description},
    {'name': 'Tạo hoá đơn', 'icon': Icons.receipt_long},
  ];

  final List<Map<String, dynamic>> managementRent = const [
    {'name': 'Quản lý toà nhà', 'icon': Icons.business},
    {'name': 'Quản lý phòng', 'icon': Icons.room_preferences},
    {'name': 'Quản lý bài đăng', 'icon': Icons.manage_search},
    {'name': 'Quản lý khách thuê', 'icon': Icons.people},
    {'name': 'Quản lý hợp đồng', 'icon': Icons.assignment},
    {'name': 'Quản lý hoá đơn', 'icon': Icons.receipt},
  ];

  final List<Map<String, String>> popularAreas = const [
    {'name': 'Trường Vinh', 'image': 'https://images.unsplash.com/photo-1568605114967-8130f3a36994?w=800'},
    {'name': 'Thành Vinh', 'image': 'https://images.unsplash.com/photo-1570129477492-45c003edd2be?w=800'},
    {'name': 'Vinh Hưng', 'image': 'https://images.unsplash.com/photo-1512917774080-9991f1c4c750?w=800'},
    {'name': 'Vinh Phú', 'image': 'https://images.unsplash.com/photo-1560448204-e02f11c3d0e2?w=800'},
    {'name': 'Vinh Lộc', 'image': 'https://images.unsplash.com/photo-1600585154340-be6161a56a0c?w=800'},
    {'name': 'Cửa Lò', 'image': 'https://images.unsplash.com/photo-1600565193348-f74bd3c7ccdf?w=800'},
  ];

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


  void _showNotificationPreview(BuildContext context, AppNotification provider) {
    final recent = provider.notifications.take(3).toList();

    if (recent.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Chưa có thông báo mới')),
      );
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


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: SafeArea(
        child: Stack(
          children: [
            SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    children: [
                      Container(
                        height: 220,
                        width: double.infinity,
                        decoration: const BoxDecoration(
                          image: DecorationImage(
                            image: NetworkImage('https://images.unsplash.com/photo-1560448204-e02f11c3d0e2?w=1000'),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      Container(
                        height: 220,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.transparent, Colors.black87],
                          ),
                        ),
                      ),
                      const Positioned(
                        bottom: 24,
                        left: 16,
                        right: 80,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('RENTIFY ĐỒNG HÀNH CÙNG BẠN', style: TextStyle(color: Colors.white70, fontSize: 14)),
                            SizedBox(height: 6),
                            Text('Tặng ngay 50K', style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
                            SizedBox(height: 4),
                            Text('Khi thuê phòng qua App RENTIFY', style: TextStyle(color: Colors.white70, fontSize: 14)),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),
                  Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: CustomSearchBar()),
                  const SizedBox(height: 24),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: InkWell(
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChatAiScreen())),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [Colors.purple, Colors.deepPurple], begin: Alignment.topLeft, end: Alignment.bottomRight),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [BoxShadow(color: Colors.purple.withAlpha(50), blurRadius: 15, offset: const Offset(0, 8))],
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(radius: 32, backgroundColor: Colors.white, child: CircleAvatar(radius: 30, backgroundImage: const NetworkImage('https://images.unsplash.com/photo-1633332755192-727a05c4013d?w=400'))),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.smart_toy, color: Colors.white, size: 28),
                                      const SizedBox(width: 8),
                                      const Text('Trợ lý AI thông minh', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                                      const Spacer(),
                                      Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), decoration: BoxDecoration(color: Colors.white.withAlpha(50), borderRadius: BorderRadius.circular(20)), child: const Text('MỚI', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12))),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  const Text('Hỏi gì cũng trả lời: giá phòng, viết tin nhắn, tóm tắt hợp đồng...', style: TextStyle(color: Colors.white, fontSize: 14)),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      const Icon(Icons.auto_awesome, color: Colors.yellow, size: 20),
                                      const SizedBox(width: 6),
                                      const Text('Đang hoạt động', style: TextStyle(color: Colors.yellow, fontWeight: FontWeight.bold)),
                                      const Spacer(),
                                      const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 20),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 15),

                  const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Text('Tạo mới', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
                  const SizedBox(height: 12),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 12, mainAxisSpacing: 12),
                    itemCount: managementCreation.length,
                    itemBuilder: (ctx, i) {
                      final item = managementCreation[i];
                      return IconMenuCard(
                        title: item['name'],
                        icon: item['icon'],
                        onTap: () {
                          if (item['name'] == 'Tạo toà nhà') Navigator.push(context, MaterialPageRoute(builder: (_) => const CreateHostelScreen()));
                          if (item['name'] == 'Tạo phòng') Navigator.push(context, MaterialPageRoute(builder: (_) => const CreateRoomScreen()));
                          if (item['name'] == 'Tạo hợp đồng') Navigator.push(context, MaterialPageRoute(builder: (_) => const CreateContractScreen()));
                          if (item['name'] == 'Tạo hoá đơn') Navigator.push(context, MaterialPageRoute(builder: (_) => const CreateInvoiceScreen()));
                        },
                      );
                    },
                  ),

                  const SizedBox(height: 20),

                  const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Text('Quản lý', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
                  const SizedBox(height: 12),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, childAspectRatio: 0.9, crossAxisSpacing: 12, mainAxisSpacing: 12),
                    itemCount: managementRent.length,
                    itemBuilder: (ctx, i) {
                      final item = managementRent[i];
                      return IconMenuCard(
                        title: item['name'],
                        icon: item['icon'],
                        onTap: () {
                          if (item['name'] == 'Quản lý toà nhà') Navigator.push(context, MaterialPageRoute(builder: (_) => const MyHostelsScreen()));
                          if (item['name'] == 'Quản lý phòng') Navigator.push(context, MaterialPageRoute(builder: (_) => const MyRoomsScreen()));
                          if (item['name'] == 'Quản lý hợp đồng') Navigator.push(context, MaterialPageRoute(builder: (_) => const MyContractsScreen()));
                          if (item['name'] == 'Quản lý hoá đơn') Navigator.push(context, MaterialPageRoute(builder: (_) => const MyInvoicesScreen()));
                        },
                      );
                    },
                  ),

                  const SizedBox(height: 24),

                  const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Text('Khám phá khu vực phổ biến', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
                  const SizedBox(height: 12),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, childAspectRatio: 1.0, crossAxisSpacing: 12, mainAxisSpacing: 12),
                    itemCount: popularAreas.length,
                    itemBuilder: (ctx, i) {
                      final item = popularAreas[i];
                      return AreaCard(name: item['name']!, imageUrl: item['image']!);
                    },
                  ),

                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        Icon(Icons.apartment, color: Color.fromARGB(255, 134, 95, 36), size: 24),
                        SizedBox(width: 8),
                        Text('Đối tác RENTIFY', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        Spacer(),
                        Text('Xem thêm', style: TextStyle(color: Colors.red, fontWeight: FontWeight.w500)),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  StreamBuilder<List<Map<String, dynamic>>>(
                    stream: Provider.of<RoomProvider>(context, listen: false).getAvailableRoomPosts(),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) return Center(child: Text('Lỗi: ${snapshot.error}'));
                      if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                      if (!snapshot.hasData || snapshot.data!.isEmpty) {
                        return const Center(child: Padding(padding: EdgeInsets.all(32), child: Text('Chưa có phòng trống nào', style: TextStyle(fontSize: 16))));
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

                          final String imageUrl = room.images.isNotEmpty ? room.images.first : 'https://via.placeholder.com/300x200';

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => RoomDetailScreen(room: room.toMap(), roomId: room.id),
                                  ),
                                );
                              },
                              child: RoomPostCard(
                                title: '${room.title} - P.${room.roomNumber}',
                                price: '${room.price.toInt().toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}đ/tháng',
                                address: room.address.isEmpty ? '' : room.address,
                                availableRooms: room.capacity - room.currentResidents > 0 ? 1 : 0,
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
                ],
              ),
            ),

            Positioned(
              top: 12,
              right: 16,
              child: _buildNotificationIcon(context),
            ),
          ],
        ),
      ),
    );
  }
}