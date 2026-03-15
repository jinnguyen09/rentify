import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import 'package:room_rental_app/providers/user_provider.dart';
import 'package:room_rental_app/providers/auth_provider.dart' as MyAuth;
import 'package:room_rental_app/screens/payment/payment_method_screen.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<UserProvider>(
      builder: (context, userProvider, child) {
        final user = userProvider.currentUser;

        if (userProvider.isLoading) {
          return const Scaffold(
            backgroundColor: Color(0xFFF5F5F5),
            body: Center(child: CircularProgressIndicator(color: Colors.red)),
          );
        }

        if (user == null) {
          return const Scaffold(
            backgroundColor: Color(0xFFF5F5F5),
            body: Center(child: Text('Không tải được thông tin người dùng')),
          );
        }

        final uid = FirebaseAuth.instance.currentUser?.uid;
        if (uid == null) {
          return const Scaffold(body: Center(child: Text('Vui lòng đăng nhập')));
        }

        final bool isLandlord = user.role == 'landlord';

        return Scaffold(
          backgroundColor: const Color(0xFFF5F5F5),
          appBar: AppBar(
            backgroundColor: const Color.fromARGB(255, 230, 77, 66),
            title: const Text('Cá nhân', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: Colors.white)),
            centerTitle: true,
            elevation: 0,
            automaticallyImplyLeading: false,
          ),
          body: ListView(
            children: [
              InkWell(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfileScreen())),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
                  decoration: const BoxDecoration(
                    color: Color.fromARGB(255, 230, 77, 66),
                    borderRadius: BorderRadius.only(bottomLeft: Radius.circular(20), bottomRight: Radius.circular(20)),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 36,
                        backgroundColor: Colors.white,
                        child: CircleAvatar(
                          radius: 33,
                          backgroundImage: user.avatar != null && user.avatar!.isNotEmpty
                              ? NetworkImage(user.avatar!)
                              : const AssetImage('assets/images/avatar_default.png') as ImageProvider,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(user.name, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            Text(user.phone ?? 'Chưa cập nhật số điện thoại', style: const TextStyle(color: Colors.white70, fontSize: 15)),
                            if (isLandlord) ...[
                              const SizedBox(height: 4),
                              Text(
                                user.bankAccountNo != null && user.bankAccountNo!.isNotEmpty
                                    ? 'STK: ${user.bankAccountNo}'
                                    : 'Chưa thêm phương thức thanh toán',
                                style: const TextStyle(color: Colors.white70, fontSize: 13),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: Colors.white, size: 32),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: LandlordStatsWidget(uid: uid),
              ),

              const SizedBox(height: 20),

              _menuItem(context, Icons.card_giftcard, 'Giới thiệu & nhận thưởng'),

              if (isLandlord)
                _menuItem(
                  context,
                  Icons.account_balance_wallet,
                  'Phương thức thanh toán',
                  color: Colors.red,
                  onTap: () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const PaymentMethodScreen()));
                  },
                ),

              _menuItem(context, Icons.favorite, 'Danh sách yêu thích phòng', onTap: () {
                Navigator.pushNamed(context, '/favorite-list');
              }),
              _menuItem(context, Icons.account_balance_wallet_outlined, 'Quản lý tài sản'),
              _menuItem(context, Icons.receipt_long, 'Quản lý đơn hàng dịch vụ'),
              _menuItem(context, Icons.report_problem_outlined, 'Báo cáo sự cố'),
              _menuItem(context, Icons.support, 'Quản lý dịch vụ chung'),
              _menuItem(context, Icons.description, 'Điều khoản & chính sách'),
              _menuItem(context, Icons.lock_reset, 'Đổi mật khẩu', onTap: () {
                Navigator.pushNamed(context, '/change_password');
              }),
              _menuItem(context, Icons.logout, 'Đăng xuất', color: Colors.red,
                  onTap: () => _showLogoutDialog(context, userProvider)),
            ],
          ),
        );
      },
    );
  }

  Widget _menuItem(BuildContext context, IconData icon, String title, {Color? color, VoidCallback? onTap}) {
    return ListTile(
      leading: Icon(icon, color: color ?? Colors.red[700]),
      title: Text(title, style: const TextStyle(fontSize: 16)),
      trailing: const Icon(Icons.chevron_right, color: Colors.grey),
      onTap: onTap ?? () => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$title - Chưa có màn hình'))),
    );
  }

  void _showLogoutDialog(BuildContext context, UserProvider userProvider) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Đăng xuất'),
        content: const Text('Bạn có chắc chắn muốn đăng xuất?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Đăng xuất', style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (confirm == true) {
      await Provider.of<MyAuth.AuthProvider>(context, listen: false).logout();
      userProvider.clear();
      if (context.mounted) {
        Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
      }
    }
  }
}

class LandlordStatsWidget extends StatelessWidget {
  final String uid;

  const LandlordStatsWidget({super.key, required this.uid});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('posts').where('ownerId', isEqualTo: uid).snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return _buildLoadingStats();
        }

        final posts = snapshot.data!.docs;

        int totalRooms = posts.length;
        int approvedRooms = 0;
        int availableRooms = 0;
        int rentedRooms = 0;
        int pendingRooms = 0;

        for (var doc in posts) {
          final data = doc.data() as Map<String, dynamic>;
          final approvalStatus = data['approvalStatus'] ?? 'pending';
          final rentStatus = data['status'] ?? 'available';

          if (approvalStatus == 'approved') {
            approvedRooms++;
            if (rentStatus == 'available') {
              availableRooms++;
            } else if (rentStatus == 'rented' || rentStatus == 'reserved') {
              rentedRooms++;
            }
          } else if (approvalStatus == 'pending') {
            pendingRooms++;
          }
        }

        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('contracts')
              .where('landlordId', isEqualTo: uid)
              .where('status', isEqualTo: 'active')
              .snapshots(),
          builder: (context, contractSnapshot) {
            int totalTenants = 0;
            if (contractSnapshot.hasData) {
              for (var doc in contractSnapshot.data!.docs) {
                final data = doc.data() as Map<String, dynamic>;
                totalTenants += 1;
                final members = data['additionalMembers'] as List<dynamic>? ?? [];
                totalTenants += members.length;
              }
            }

            return _buildStatCard(
              totalRooms: totalRooms,
              approvedRooms: approvedRooms,
              availableRooms: availableRooms,
              rentedRooms: rentedRooms,
              totalTenants: totalTenants,
              pendingRooms: pendingRooms,
            );
          },
        );
      },
    );
  }

  Widget _buildStatCard({
    required int totalRooms,
    required int approvedRooms,
    required int availableRooms,
    required int rentedRooms,
    required int totalTenants,
    required int pendingRooms,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Thông tin cho thuê', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _buildRentalInfo('Tổng bài đăng', totalRooms.toString(), Icons.post_add)),
              Expanded(child: _buildRentalInfo('Tổng khách thuê', totalTenants.toString(), Icons.person_outline, color: Colors.purple)),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _buildRentalInfo('Còn trống', availableRooms.toString(), Icons.home_outlined, color: Colors.blue)),
              Expanded(child: _buildRentalInfo('Đã thuê', rentedRooms.toString(), Icons.people, color: Colors.orange)),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _buildRentalInfo('Đã duyệt', approvedRooms.toString(), Icons.check_circle, color: Colors.green)),
              Expanded(child: _buildRentalInfo('Chưa duyệt', pendingRooms.toString(), Icons.check_circle, color: Colors.red)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRentalInfo(String title, String value, IconData icon, {Color? color}) {
    return Column(
      children: [
        Icon(icon, color: color ?? Colors.red, size: 28),
        const SizedBox(height: 8),
        Text(title, style: const TextStyle(fontSize: 13, color: Colors.grey)),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildLoadingStats() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
      child: const Center(child: CircularProgressIndicator(color: Colors.red)),
    );
  }
}