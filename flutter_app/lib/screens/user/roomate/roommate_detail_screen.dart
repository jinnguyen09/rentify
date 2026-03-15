import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:room_rental_app/screens/landlord/edit_profile_screen.dart';
import 'package:room_rental_app/screens/message/chat_detail_screen.dart';
import 'package:room_rental_app/screens/user/profile/other_profile_screen.dart';
import 'package:share_plus/share_plus.dart';

class RoommateDetailScreen extends StatefulWidget {
  final Map<String, dynamic> postData;

  const RoommateDetailScreen({super.key, required this.postData});

  @override
  State<RoommateDetailScreen> createState() => _RoommateDetailScreenState();
}

class _RoommateDetailScreenState extends State<RoommateDetailScreen> {
  bool isFavorite = false;
  final String currentUserId = FirebaseAuth.instance.currentUser?.uid ?? "";

  @override
  void initState() {
    super.initState();
    _checkIfFavorite();
  }

  void _checkIfFavorite() async {
    if (currentUserId.isEmpty || widget.postData['id'] == null) return;

    final doc = await FirebaseFirestore.instance
        .collection('favorites')
        .doc('${currentUserId}_${widget.postData['id']}')
        .get();

    if (mounted) {
      setState(() {
        isFavorite = doc.exists;
      });
    }
  }

  String formatPrice(dynamic price) {
    if (price == null || price.toString().isEmpty) return "Thỏa thuận";
    final formatter = NumberFormat("#,###", "vi_VN");
    try {
      double value = double.parse(price.toString());
      return "${formatter.format(value).replaceAll(',', '.')} đ/tháng";
    } catch (e) {
      return "$price đ/tháng";
    }
  }

  // Hàm thực hiện chia sẻ bài đăng
  void _sharePost() {
    final String title = widget.postData['title'] ?? 'Tìm phòng trọ/ở ghép';
    final String address = widget.postData['address'] ?? 'Đang cập nhật';
    final String price = formatPrice(widget.postData['price']);

    Share.share(
      'Phòng trọ mới đăng: $title\nĐịa chỉ: $address\nGiá: $price\nXem chi tiết trên ứng dụng tìm phòng trọ!',
      subject: 'Chia sẻ bài đăng',
    );
  }

  void _navigateToUserProfile() {
    final String? ownerId =
        widget.postData['userId'] ?? widget.postData['ownerId'];

    if (ownerId == null) {
      _showSnackBar("Không tìm thấy thông tin người dùng!");
      return;
    }

    if (ownerId == currentUserId) {
      // _showSnackBar("Đây là bài đăng của bạn", isError: false);
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => EditProfileScreen()),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => OtherProfileScreen(userId: ownerId),
      ),
    );

    _showSnackBar("Chức năng xem hồ sơ đang được kết nối...", isError: false);
  }

  void _toggleFavorite() async {
    if (currentUserId.isEmpty) {
      _showSnackBar("Vui lòng đăng nhập!");
      return;
    }

    final String? postId = widget.postData['id'];
    if (postId == null) {
      _showSnackBar("Lỗi: Không tìm thấy ID bài đăng!");
      return;
    }

    final favRef = FirebaseFirestore.instance.collection('favorites');
    String docId = '${currentUserId}_$postId';

    setState(() => isFavorite = !isFavorite);

    try {
      if (isFavorite) {
        await favRef.doc(docId).set({
          'userId': currentUserId,
          'postId': postId,
          'savedAt': FieldValue.serverTimestamp(),
        });
        _showSnackBar("Đã thêm vào yêu thích", isError: false);
      } else {
        await favRef.doc(docId).delete();
        _showSnackBar("Đã xóa khỏi yêu thích", isError: false);
      }
    } catch (e) {
      setState(() => isFavorite = !isFavorite);
      _showSnackBar("Lỗi hệ thống: $e");
    }
  }

  void _showReportDialog() {
    final List<String> reportReasons = [
      "Thông tin sai sự thật",
      "Giá quá cao so với thực tế",
      "Lừa đảo / Đặt cọc ảo",
      "Hình ảnh không phù hợp",
      "Phòng đã cho thuê/Đã tìm được người",
    ];

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              "Báo cáo bài đăng này",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            ...reportReasons.map(
              (reason) => ListTile(
                leading: const Icon(Icons.report_problem, color: Colors.orange),
                title: Text(reason),
                onTap: () {
                  FirebaseFirestore.instance.collection('reports').add({
                    'postId': widget.postData['id'],
                    'reporterId': currentUserId,
                    'reason': reason,
                    'timestamp': FieldValue.serverTimestamp(),
                  });
                  Navigator.pop(context);
                  _showSnackBar("Cảm ơn phản hồi của bạn!", isError: false);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSnackBar(String message, {bool isError = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        duration: const Duration(seconds: 1),
      ),
    );
  }

  Widget _buildUserInfoSection() {
    final String? ownerId =
        widget.postData['userId'] ?? widget.postData['ownerId'];
    final String ownerName =
        widget.postData['userName'] ??
        widget.postData['ownerName'] ??
        'Người đăng tin';
    final String? ownerAvatar =
        widget.postData['userAvatar'] ?? widget.postData['ownerAvatar'];

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(ownerId)
          .snapshots(),
      builder: (context, snapshot) {
        bool isOnline = false;
        if (snapshot.hasData && snapshot.data!.exists) {
          final userData = snapshot.data!.data() as Map<String, dynamic>;
          isOnline = userData['isOnline'] ?? false;
        }

        return GestureDetector(
          onTap: _navigateToUserProfile,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Row(
              children: [
                Stack(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: Colors.orange.shade100,
                      backgroundImage: ownerAvatar != null
                          ? NetworkImage(ownerAvatar)
                          : null,
                      child: ownerAvatar == null
                          ? const Icon(
                              Icons.person,
                              color: Colors.orange,
                              size: 30,
                            )
                          : null,
                    ),
                    Positioned(
                      right: 2,
                      bottom: 2,
                      child: Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          color: isOnline ? Colors.green : Colors.grey,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ownerName,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Row(
                        children: [
                          Text(
                            isOnline ? "Đang hoạt động" : "Ngoại tuyến",
                            style: TextStyle(
                              color: isOnline ? Colors.green : Colors.grey,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: Colors.grey),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<dynamic> images = widget.postData['images'] ?? [];
    final Map<String, dynamic> extraCosts = widget.postData['extraCosts'] ?? {};
    final List<dynamic> services = widget.postData['services'] ?? [];

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 350,
            pinned: true,
            backgroundColor: Colors.orange,
            actions: [
              IconButton(
                icon: const Icon(Icons.share, color: Colors.white),
                onPressed: _sharePost,
              ),
              IconButton(
                icon: const Icon(
                  Icons.report_gmailerrorred,
                  color: Colors.white,
                ),
                onPressed: _showReportDialog,
              ),
              IconButton(
                icon: Icon(
                  isFavorite ? Icons.favorite : Icons.favorite_border,
                  color: isFavorite ? Colors.red : Colors.white,
                ),
                onPressed: _toggleFavorite,
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: images.isNotEmpty
                  ? PageView.builder(
                      itemCount: images.length,
                      itemBuilder: (context, index) =>
                          Image.network(images[index], fit: BoxFit.cover),
                    )
                  : const Center(
                      child: Icon(Icons.image, size: 100, color: Colors.white),
                    ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.postData['title'] ?? 'Chưa có tiêu đề',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    formatPrice(widget.postData['price']),
                    style: const TextStyle(
                      fontSize: 20,
                      color: Colors.red,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Divider(height: 32),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildInfoItem(
                        Icons.straighten,
                        '${widget.postData['area']} m²',
                        'Diện tích',
                      ),
                      _buildInfoItem(
                        Icons.wc,
                        widget.postData['gender'] ?? 'Tất cả',
                        'Giới tính',
                      ),
                      _buildInfoItem(
                        Icons.location_city,
                        widget.postData['district'] ?? '',
                        'Khu vực',
                      ),
                    ],
                  ),
                  const Divider(height: 32),
                  _buildSectionTitle('Thông tin người đăng'),
                  const SizedBox(height: 10),
                  _buildUserInfoSection(),
                  const SizedBox(height: 24),
                  _buildSectionTitle('Địa chỉ'),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on,
                        color: Colors.red,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          widget.postData['address'] ?? 'Đang cập nhật',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  if (extraCosts.isNotEmpty) ...[
                    _buildSectionTitle('Chi phí khác'),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        children: extraCosts.entries
                            .map((e) => _buildCostRow(e.key, e.value))
                            .toList(),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                  if (services.isNotEmpty) ...[
                    _buildSectionTitle('Tiện ích & Dịch vụ'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: services
                          .map(
                            (s) => Chip(
                              label: Text(
                                s.toString(),
                                style: const TextStyle(fontSize: 12),
                              ),
                              backgroundColor: Colors.white,
                              side: BorderSide(color: Colors.orange.shade200),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 24),
                  ],
                  _buildSectionTitle('Mô tả chi tiết'),
                  const SizedBox(height: 8),
                  Text(
                    widget.postData['description'] ??
                        'Không có mô tả chi tiết.',
                    style: const TextStyle(height: 1.5, fontSize: 15),
                  ),
                  const SizedBox(height: 120),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomSheet: _buildBottomContactBar(),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
    );
  }

  Widget _buildInfoItem(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, color: Colors.orange),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }

  Widget _buildCostRow(String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.black87)),
          Text(
            "${NumberFormat("#,###", "vi_VN").format(double.parse(value.toString())).replaceAll(',', '.')} đ",
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.orange,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleMessaging() async {
    if (currentUserId.isEmpty) {
      _showSnackBar("Vui lòng đăng nhập để nhắn tin!");
      return;
    }

    final String? peerId =
        widget.postData['userId'] ?? widget.postData['ownerId'];
    if (peerId == null) {
      _showSnackBar("Không tìm thấy thông tin người đăng!");
      return;
    }

    if (peerId == currentUserId) {
      _showSnackBar("Đây là bài đăng của bạn", isError: false);
      return;
    }

    try {
      final List<String> ids = [currentUserId, peerId]..sort();
      final String conversationId = ids.join('_');

      final myConvoRef = FirebaseFirestore.instance
          .collection('users')
          .doc(currentUserId)
          .collection('conversations')
          .doc(conversationId);

      final convoSnap = await myConvoRef.get();

      if (!convoSnap.exists) {
        final myDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(currentUserId)
            .get();
        final myData = myDoc.data() as Map<String, dynamic>? ?? {};

        final now = FieldValue.serverTimestamp();
        final String initialMsg =
            'Tôi đang quan tâm đến bài đăng: ${widget.postData['title']}';

        await myConvoRef.set({
          'id': conversationId,
          'peerId': peerId,
          'peerName':
              widget.postData['userName'] ??
              widget.postData['ownerName'] ??
              'Người dùng',
          'peerAvatarUrl':
              widget.postData['userAvatar'] ??
              widget.postData['ownerAvatar'] ??
              '',
          'lastMessage': initialMsg,
          'lastMessageTime': now,
          'unread': 0,
        }, SetOptions(merge: true));

        await FirebaseFirestore.instance
            .collection('users')
            .doc(peerId)
            .collection('conversations')
            .doc(conversationId)
            .set({
              'id': conversationId,
              'peerId': currentUserId,
              'peerName':
                  myData['name'] ?? myData['displayName'] ?? 'Người dùng',
              'peerAvatarUrl': myData['avatar'] ?? myData['photoUrl'] ?? '',
              'lastMessage': initialMsg,
              'lastMessageTime': now,
              'unread': 1,
            }, SetOptions(merge: true));

        await FirebaseFirestore.instance
            .collection('conversations')
            .doc(conversationId)
            .set({
              'members': [currentUserId, peerId],
              'lastMessage': initialMsg,
              'lastMessageTime': now,
            }, SetOptions(merge: true));
      }

      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ChatDetailScreen(
              userName:
                  widget.postData['userName'] ??
                  widget.postData['ownerName'] ??
                  'Người dùng',
              conversationId: conversationId,
              peerId: peerId,
            ),
          ),
        );
      }
    } catch (e) {
      _showSnackBar("Lỗi khi mở cuộc trò chuyện: $e");
    }
  }

  Widget _buildBottomContactBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.black12)),
      ),
      child: Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.phone),
              label: const Text('Gọi ngay'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _handleMessaging,
              icon: const Icon(Icons.chat),
              label: const Text('Nhắn tin'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
