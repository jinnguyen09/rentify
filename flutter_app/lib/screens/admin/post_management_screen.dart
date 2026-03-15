import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class PostManagementScreen extends StatefulWidget {
  const PostManagementScreen({super.key});

  @override
  State<PostManagementScreen> createState() => _PostManagementScreenState();
}

class _PostManagementScreenState extends State<PostManagementScreen> {
  String _filterApprovalStatus = 'pending'; 
  final TextEditingController _searchController = TextEditingController();

  Map<String, List<QueryDocumentSnapshot>> groupedPosts = {};
  Map<String, Map<String, dynamic>> ownerInfo = {};

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quản lý bài đăng'),
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.grey[50],
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Tìm theo tiêu đề, địa chỉ...',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 12),
                DropdownButton<String>(
                  value: _filterApprovalStatus,
                  items: [
                    {'value': 'all', 'label': 'Tất cả'},
                    {'value': 'pending', 'label': 'Chờ duyệt'},
                    {'value': 'approved', 'label': 'Đã duyệt'},
                    {'value': 'rejected', 'label': 'Bị từ chối'},
                  ].map((e) => DropdownMenuItem<String>(
                    value: e['value'] as String,
                    child: Text(e['label'] as String),
                  )).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _filterApprovalStatus = val);
                  },
                ),
              ],
            ),
          ),

          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('posts')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) return const Center(child: Text('Lỗi tải dữ liệu'));
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

                var docs = snapshot.data!.docs;

                if (_filterApprovalStatus != 'all') {
                  docs = docs.where((doc) => doc['approvalStatus'] == _filterApprovalStatus).toList();
                }

                final query = _searchController.text.toLowerCase();
                if (query.isNotEmpty) {
                  docs = docs.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final title = (data['title'] ?? '').toString().toLowerCase();
                    final address = (data['address'] ?? '').toString().toLowerCase();
                    return title.contains(query) || address.contains(query);
                  }).toList();
                }

                if (docs.isEmpty) {
                  return const Center(child: Text('Không có bài đăng nào', style: TextStyle(color: Colors.grey)));
                }

                groupedPosts.clear();
                ownerInfo.clear();

                for (var doc in docs) {
                  final data = doc.data() as Map<String, dynamic>;
                  final ownerId = data['ownerId'] as String? ?? 'unknown';

                  groupedPosts.putIfAbsent(ownerId, () => []);
                  groupedPosts[ownerId]!.add(doc);
                }

                return FutureBuilder(
                  future: _loadOwnerInfo(groupedPosts.keys.toList()),
                  builder: (context, _) {
                    return ListView(
                      children: groupedPosts.entries.map((entry) {
                        final ownerId = entry.key;
                        final posts = entry.value;
                        final info = ownerInfo[ownerId] ?? {'name': 'Chủ trọ không xác định', 'avatar': null};

                        return ExpansionTile(
                          leading: CircleAvatar(
                            backgroundImage: info['avatar'] != null ? NetworkImage(info['avatar']) : null,
                            child: info['avatar'] == null ? const Icon(Icons.person) : null,
                          ),
                          title: Text(info['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('${posts.length} bài đăng'),
                          children: posts.map((doc) {
                            final data = doc.data() as Map<String, dynamic>;
                            final postId = doc.id;

                            return Card(
                              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                              child: ListTile(
                                leading: data['images'] != null && (data['images'] as List).isNotEmpty
                                    ? ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: Image.network(data['images'][0], width: 60, height: 60, fit: BoxFit.cover),
                                      )
                                    : const Icon(Icons.home, size: 40),
                                title: Text(data['title'] ?? 'Không có tiêu đề'),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(data['address'] ?? 'Không có địa chỉ'),
                                    Row(
                                      children: [
                                        _approvalStatusChip(data['approvalStatus']),
                                        const SizedBox(width: 8),
                                        _rentStatusChip(data['status']),
                                      ],
                                    ),
                                  ],
                                ),
                                trailing: _actionButtons(postId, data['approvalStatus']),
                              ),
                            );
                          }).toList(),
                        );
                      }).toList(),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _approvalStatusChip(String? approvalStatus) {
    Color color;
    String text;
    switch (approvalStatus) {
      case 'pending':
        color = Colors.orange;
        text = 'Chờ duyệt';
        break;
      case 'approved':
        color = Colors.green;
        text = 'Đã duyệt';
        break;
      case 'rejected':
        color = Colors.red;
        text = 'Bị từ chối';
        break;
      default:
        color = Colors.grey;
        text = 'Không rõ';
    }
    return Chip(
      label: Text(text, style: const TextStyle(color: Colors.white, fontSize: 11)),
      backgroundColor: color,
    );
  }

  Widget _rentStatusChip(String? rentStatus) {
    Color color;
    String text;
    switch (rentStatus) {
      case 'available':
        color = Colors.blue;
        text = 'Còn trống';
        break;
      case 'reserved':
        color = Colors.purple;
        text = 'Đặt cọc';
        break;
      case 'rented':
        color = Colors.red;
        text = 'Đã thuê';
        break;
      case 'maintenance':
        color = Colors.brown;
        text = 'Bảo trì';
        break;
      default:
        color = Colors.grey;
        text = 'Không rõ';
    }
    return Chip(
      label: Text(text, style: const TextStyle(color: Colors.white, fontSize: 11)),
      backgroundColor: color,
    );
  }

  Widget _actionButtons(String postId, String currentApprovalStatus) {
    if (currentApprovalStatus == 'pending') {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.check_circle, color: Colors.green),
            onPressed: () => _approvePost(postId),
            tooltip: 'Duyệt bài',
          ),
          IconButton(
            icon: const Icon(Icons.cancel, color: Colors.red),
            onPressed: () => _rejectPost(postId),
            tooltip: 'Từ chối',
          ),
        ],
      );
    }
    return const SizedBox.shrink();
  }

  Future<void> _approvePost(String postId) async {
    await FirebaseFirestore.instance.collection('posts').doc(postId).update({
      'approvalStatus': 'approved',
      'updatedAt': FieldValue.serverTimestamp(),
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Đã duyệt bài đăng'), backgroundColor: Colors.green),
    );
  }

  Future<void> _rejectPost(String postId) async {
    final reasonController = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Từ chối bài đăng'),
        content: TextField(
          controller: reasonController,
          decoration: const InputDecoration(hintText: 'Nhập lý do từ chối (tùy chọn)'),
          maxLines: 3,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Hủy')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, reasonController.text.trim()),
            child: const Text('Từ chối', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (reason != null) {
      await FirebaseFirestore.instance.collection('posts').doc(postId).update({
        'approvalStatus': 'rejected',
        'rejectedReason': reason.isEmpty ? 'Không có lý do' : reason,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã từ chối bài đăng'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _loadOwnerInfo(List<String> ownerIds) async {
    for (var ownerId in ownerIds) {
      if (ownerId == 'unknown') continue;
      try {
        final userDoc = await FirebaseFirestore.instance.collection('users').doc(ownerId).get();
        if (userDoc.exists) {
          final data = userDoc.data()!;
          ownerInfo[ownerId] = {
            'name': data['name'] ?? 'Chủ trọ',
            'avatar': data['avatar'],
          };
        }
      } catch (e) {
        ownerInfo[ownerId] = {'name': 'Chủ trọ không xác định', 'avatar': null};
      }
    }
  }
}