import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:room_rental_app/models/users.dart';

class ManageUsersScreen extends StatefulWidget {
  const ManageUsersScreen({super.key});

  @override
  State<ManageUsersScreen> createState() => _ManageUsersScreenState();
}

class _ManageUsersScreenState extends State<ManageUsersScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final TextEditingController _searchController = TextEditingController();

  String _selectedRole = 'Tất cả';
  String _searchQuery = '';

  final DateFormat dateFmt = DateFormat('dd/MM/yyyy HH:mm');

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() => _searchQuery = _searchController.text.toLowerCase());
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quản lý người dùng'),
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      labelText: 'Tìm kiếm theo tên',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      filled: true,
                      fillColor: Colors.grey[100],
                    ),
                  ),
                ),
                const SizedBox(width: 20),
                DropdownButton<String>(
                  value: _selectedRole,
                  items: ['Tất cả', 'user', 'landlord'].map((role) {
                    return DropdownMenuItem(
                      value: role,
                      child: Text(role == 'user' ? 'Người dùng' : role == 'landlord' ? 'Chủ trọ' : 'Tất cả'),
                    );
                  }).toList(),
                  onChanged: (val) => setState(() => _selectedRole = val!),
                  borderRadius: BorderRadius.circular(12),
                  underline: const SizedBox(),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  style: const TextStyle(fontSize: 16, color: Colors.black87),
                ),
              ],
            ),
            const SizedBox(height: 24),

            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: _firestore.collection('users').orderBy('createAt', descending: true).snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return const Center(child: Text('Chưa có người dùng nào'));
                  }

                  final users = snapshot.data!.docs.map((doc) {
                    final user = Users.fromJson(doc.data() as Map<String, dynamic>);
                    return user.copyWith(userId: doc.id);
                  }).where((user) {
                    if (_selectedRole != 'Tất cả' && user.role != _selectedRole) return false;
                    return _searchQuery.isEmpty || user.name.toLowerCase().contains(_searchQuery);
                  }).toList();

                  return ListView.builder(
                    itemCount: users.length,
                    itemBuilder: (context, index) {
                      final user = users[index];
                      return Card(
                        elevation: 4,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(16),
                          leading: CircleAvatar(
                            backgroundImage: user.avatar != null ? NetworkImage(user.avatar!) : null,
                            child: user.avatar == null ? Text(user.name[0].toUpperCase()) : null,
                          ),
                          title: Text(user.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Email: ${user.email}'),
                              Text('SĐT: ${user.phone ?? 'Chưa có'}'),
                              Text('Role: ${user.role == 'user' ? 'Người dùng' : 'Chủ trọ'}'),
                              Text('Trạng thái: ${user.status}'),
                              Text('Tạo lúc: ${dateFmt.format(user.createAt.toDate())}'),
                            ],
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: Icon(
                                  user.status == 'active' ? Icons.lock_open : Icons.lock,
                                  color: Colors.orange,
                                ),
                                tooltip: user.status == 'active' ? 'Khóa tài khoản' : 'Mở khóa',
                                onPressed: () => _toggleUserStatus(user),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_forever, color: Colors.red),
                                tooltip: 'Xóa tài khoản vĩnh viễn',
                                onPressed: () => _confirmDeleteUser(user),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _toggleUserStatus(Users user) async {
    final newStatus = user.status == 'active' ? 'blocked' : 'active';
    await _firestore.collection('users').doc(user.userId).update({'status': newStatus});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Đã ${newStatus == 'active' ? 'mở khóa' : 'khóa'} tài khoản ${user.name}')),
    );
  }

  Future<void> _confirmDeleteUser(Users user) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: const [
            Icon(Icons.warning_amber_rounded, color: Colors.red, size: 32),
            SizedBox(width: 12),
            Text('XÓA TÀI KHOẢN VĨNH VIỄN'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Bạn đang xóa tài khoản:', style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text('• Tên: ${user.name}'),
            Text('• Email: ${user.email}'),
            Text('• Vai trò: ${user.role == 'user' ? 'Khách thuê' : 'Chủ trọ'}'),
            const SizedBox(height: 16),
            const Text(
              'CẢNH BÁO: HÀNH ĐỘNG NÀY KHÔNG THỂ HOÀN TÁC!\n'
              'Toàn bộ dữ liệu liên quan sẽ bị xóa vĩnh viễn:\n'
              '• Tài khoản người dùng\n'
              '• Toà nhà, phòng trọ (nếu là chủ trọ)\n'
              '• Hợp đồng & hóa đơn\n'
              '• Tin nhắn, đánh giá...',
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy', style: TextStyle(fontSize: 16)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xóa vĩnh viễn', style: TextStyle(color: Colors.white, fontSize: 16)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final batch = _firestore.batch();

      final userRef = _firestore.collection('users').doc(user.userId);
      batch.delete(userRef);

      if (user.role == 'landlord') {
        final hostelsSnap = await _firestore
            .collection('hostels')
            .where('ownerId', isEqualTo: user.userId)
            .get();

        for (var hostelDoc in hostelsSnap.docs) {
          final roomsSnap = await hostelDoc.reference.collection('rooms').get();
          for (var roomDoc in roomsSnap.docs) {
            final contractsSnap = await _firestore
                .collection('contracts')
                .where('roomId', isEqualTo: roomDoc.id)
                .get();

            for (var contractDoc in contractsSnap.docs) {
              final invoicesSnap = await _firestore
                  .collection('invoices')
                  .where('contractId', isEqualTo: contractDoc.id)
                  .get();
              for (var invoiceDoc in invoicesSnap.docs) {
                batch.delete(invoiceDoc.reference);
              }
              batch.delete(contractDoc.reference);
            }
            batch.delete(roomDoc.reference);
          }
          batch.delete(hostelDoc.reference);
        }
      } else if (user.role == 'user') {
        final contractsSnap = await _firestore
            .collection('contracts')
            .where('tenantId', isEqualTo: user.userId)
            .get();

        for (var contractDoc in contractsSnap.docs) {
          final invoicesSnap = await _firestore
              .collection('invoices')
              .where('contractId', isEqualTo: contractDoc.id)
              .get();
          for (var invoiceDoc in invoicesSnap.docs) {
            batch.delete(invoiceDoc.reference);
          }
          batch.delete(contractDoc.reference);
        }
      }

      await batch.commit();

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Đã xóa hoàn toàn tài khoản ${user.name} và mọi dữ liệu liên quan'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      debugPrint('Lỗi khi xóa tài khoản: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi khi xóa: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}