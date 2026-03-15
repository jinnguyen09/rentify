import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:share_plus/share_plus.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'market_screen.dart';
import 'package:room_rental_app/screens/message/chat_detail_screen.dart';

class PostDetailScreen extends StatefulWidget {
  final Post post;
  final String postId;

  const PostDetailScreen({super.key, required this.post, required this.postId});

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  final TextEditingController _commentController = TextEditingController();
  final FocusNode _commentFocus = FocusNode();
  final User? currentUser = FirebaseAuth.instance.currentUser;
  String? _editingCommentId;

  @override
  void initState() {
    super.initState();
    timeago.setLocaleMessages('vi', timeago.ViMessages());
  }

  @override
  void dispose() {
    _commentController.dispose();
    _commentFocus.dispose();
    super.dispose();
  }

  String _generateConversationId(String a, String b) {
    final list = [a, b]..sort();
    return '${list[0]}_${list[1]}';
  }

  Future<void> _handleMessaging(
    String sellerId,
    String sellerName,
    String sellerAvatar,
  ) async {
    if (currentUser == null) {
      _showSnackBar("Vui lòng đăng nhập để nhắn tin!");
      return;
    }

    if (sellerId == currentUser!.uid) {
      _showSnackBar("Đây là bài đăng của bạn", isError: false);
      return;
    }

    try {
      final String myId = currentUser!.uid;
      final String convoId = _generateConversationId(myId, sellerId);

      final myConvoRef = FirebaseFirestore.instance
          .collection('users')
          .doc(myId)
          .collection('conversations')
          .doc(convoId);

      final convoSnap = await myConvoRef.get();

      if (!convoSnap.exists) {
        final now = FieldValue.serverTimestamp();
        DocumentSnapshot myDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(myId)
            .get();
        final myData = myDoc.data() as Map<String, dynamic>? ?? {};

        final String initialMsg =
            'Tôi quan tâm đến món đồ: ${widget.post.title}';

        await myConvoRef.set({
          'id': convoId,
          'peerId': sellerId,
          'peerName': sellerName,
          'peerAvatarUrl': sellerAvatar,
          'lastMessage': initialMsg,
          'lastMessageTime': now,
          'unread': 0,
        }, SetOptions(merge: true));

        await FirebaseFirestore.instance
            .collection('users')
            .doc(sellerId)
            .collection('conversations')
            .doc(convoId)
            .set({
              'id': convoId,
              'peerId': myId,
              'peerName':
                  myData['name'] ?? myData['displayName'] ?? 'Người dùng',
              'peerAvatarUrl': myData['avatar'] ?? myData['photoUrl'] ?? '',
              'lastMessage': initialMsg,
              'lastMessageTime': now,
              'unread': 1,
            }, SetOptions(merge: true));

        await FirebaseFirestore.instance
            .collection('conversations')
            .doc(convoId)
            .set({
              'members': [myId, sellerId],
              'lastMessage': initialMsg,
              'lastMessageTime': now,
            }, SetOptions(merge: true));
      }

      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ChatDetailScreen(
              userName: sellerName,
              conversationId: convoId,
              peerId: sellerId,
            ),
          ),
        );
      }
    } catch (e) {
      _showSnackBar("Lỗi khi mở cuộc trò chuyện: $e");
    }
  }

  void _showSnackBar(String message, {bool isError = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Widget _buildAvatarWithStatus(
    String avatarUrl,
    bool isOnline, {
    double radius = 20,
  }) {
    return Stack(
      children: [
        CircleAvatar(
          radius: radius,
          backgroundColor: Colors.grey[200],
          backgroundImage: avatarUrl.isNotEmpty
              ? NetworkImage(avatarUrl)
              : null,
          child: avatarUrl.isEmpty
              ? Icon(Icons.person, size: radius, color: Colors.grey)
              : null,
        ),
        if (isOnline)
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              height: radius * 0.5,
              width: radius * 0.5,
              decoration: BoxDecoration(
                color: Colors.green,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _handleComment() async {
    if (_commentController.text.trim().isEmpty || currentUser == null) return;
    final content = _commentController.text.trim();

    try {
      if (_editingCommentId != null) {
        await FirebaseFirestore.instance
            .collection('market_posts')
            .doc(widget.postId)
            .collection('comments')
            .doc(_editingCommentId)
            .update({'content': content});
        setState(() => _editingCommentId = null);
      } else {
        DocumentSnapshot userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(currentUser!.uid)
            .get();

        String realName = currentUser!.displayName ?? "Người dùng";
        String realAvatar = currentUser!.photoURL ?? "";

        if (userDoc.exists) {
          Map<String, dynamic> userData =
              userDoc.data() as Map<String, dynamic>;
          realName = userData['name'] ?? userData['displayName'] ?? realName;
          realAvatar = userData['avatar'] ?? userData['photoUrl'] ?? realAvatar;
        }

        await FirebaseFirestore.instance
            .collection('market_posts')
            .doc(widget.postId)
            .collection('comments')
            .add({
              'userId': currentUser!.uid,
              'userName': realName,
              'userAvatar': realAvatar,
              'content': content,
              'createdAt': FieldValue.serverTimestamp(),
            });
      }
      _commentController.clear();
      _commentFocus.unfocus();
    } catch (e) {
      debugPrint("Lỗi gửi bình luận: $e");
    }
  }

  Future<void> _deleteComment(String commentId) async {
    await FirebaseFirestore.instance
        .collection('market_posts')
        .doc(widget.postId)
        .collection('comments')
        .doc(commentId)
        .delete();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          'Chi tiết tin đăng',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        backgroundColor: Colors.orange,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined, color: Colors.white),
            onPressed: () => Share.share(
              'Xem món đồ này: ${widget.post.title}\nGiá: ${widget.post.total}đ',
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildImageBanner(),
                  _buildMainInfo(),
                  const Divider(
                    thickness: 1,
                    color: Color(0xFFEEEEEE),
                    indent: 16,
                    endIndent: 16,
                  ),
                  _buildSellerInfo(),
                  const Divider(thickness: 8, color: Color(0xFFF5F5F5)),
                  _buildCommentSection(),
                ],
              ),
            ),
          ),
          _buildCommentInput(),
        ],
      ),
    );
  }

  Widget _buildSellerInfo() {
    final String? sellerId = widget.post.userId;
    if (sellerId == null || sellerId.isEmpty) return const SizedBox();

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(sellerId)
          .snapshots(),
      builder: (context, snapshot) {
        String name = "Người đăng tin";
        String avatar = "";
        bool isOnline = false;

        if (snapshot.hasData && snapshot.data!.exists) {
          var data = snapshot.data!.data() as Map<String, dynamic>;
          name = data['name'] ?? data['displayName'] ?? "Thành viên";
          avatar = data['avatar'] ?? data['photoUrl'] ?? "";
          isOnline = data['isOnline'] ?? false;
        }

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              _buildAvatarWithStatus(avatar, isOnline, radius: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: Colors.black87,
                      ),
                    ),
                    Text(
                      isOnline ? 'Đang hoạt động' : 'Ngoại tuyến',
                      style: TextStyle(
                        color: isOnline ? Colors.green : Colors.grey,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => _handleMessaging(sellerId, name, avatar),
                icon: const Icon(Icons.message, size: 18),
                label: const Text('Nhắn tin'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCommentSection() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Hỏi đáp & Bình luận',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 16),
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('market_posts')
                .doc(widget.postId)
                .collection('comments')
                .orderBy('createdAt', descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const SizedBox();
              final docs = snapshot.data!.docs;
              return ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final data = docs[index].data() as Map<String, dynamic>;
                  final commentId = docs[index].id;
                  final String commentUserId = data['userId'] ?? "";
                  final date =
                      (data['createdAt'] as Timestamp?)?.toDate() ??
                      DateTime.now();

                  return StreamBuilder<DocumentSnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('users')
                        .doc(commentUserId)
                        .snapshots(),
                    builder: (context, userSnap) {
                      String cName = data['userName'] ?? "Ẩn danh";
                      String cAvatar = data['userAvatar'] ?? "";
                      bool cOnline = false;

                      if (userSnap.hasData && userSnap.data!.exists) {
                        var uData =
                            userSnap.data!.data() as Map<String, dynamic>;
                        cName = uData['name'] ?? uData['displayName'] ?? cName;
                        cAvatar =
                            uData['avatar'] ?? uData['photoUrl'] ?? cAvatar;
                        cOnline = uData['isOnline'] ?? false;
                      }

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildAvatarWithStatus(
                              cAvatar,
                              cOnline,
                              radius: 18,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF2F3F5),
                                      borderRadius: BorderRadius.circular(15),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          cName,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          data['content'] ?? '',
                                          style: const TextStyle(
                                            fontSize: 14,
                                            color: Colors.black87,
                                            height: 1.3,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      left: 8,
                                      top: 4,
                                    ),
                                    child: Text(
                                      timeago.format(date, locale: 'vi'),
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (currentUser != null &&
                                commentUserId == currentUser!.uid)
                              PopupMenuButton<String>(
                                icon: const Icon(
                                  Icons.more_horiz,
                                  size: 20,
                                  color: Colors.grey,
                                ),
                                onSelected: (value) {
                                  if (value == 'edit') {
                                    setState(() {
                                      _editingCommentId = commentId;
                                      _commentController.text = data['content'];
                                      _commentFocus.requestFocus();
                                    });
                                  } else if (value == 'delete') {
                                    _deleteComment(commentId);
                                  }
                                },
                                itemBuilder: (context) => [
                                  const PopupMenuItem(
                                    value: 'edit',
                                    child: Text('Sửa'),
                                  ),
                                  const PopupMenuItem(
                                    value: 'delete',
                                    child: Text(
                                      'Xóa',
                                      style: TextStyle(color: Colors.red),
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      );
                    },
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCommentInput() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey[200]!)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 5,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _commentController,
                focusNode: _commentFocus,
                decoration: InputDecoration(
                  hintText: _editingCommentId != null
                      ? 'Sửa bình luận...'
                      : 'Viết bình luận...',
                  filled: true,
                  fillColor: const Color(0xFFF0F2F5),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(25),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  suffixIcon: _editingCommentId != null
                      ? IconButton(
                          icon: const Icon(Icons.close, size: 20),
                          onPressed: () => setState(() {
                            _editingCommentId = null;
                            _commentController.clear();
                          }),
                        )
                      : null,
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _handleComment,
              child: CircleAvatar(
                backgroundColor: _editingCommentId != null
                    ? Colors.blue
                    : Colors.orange,
                radius: 20,
                child: const Icon(
                  Icons.send_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMainInfo() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.post.title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${widget.post.total}đ',
            style: const TextStyle(
              fontSize: 22,
              color: Colors.red,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.location_on, size: 16, color: Colors.grey),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  widget.post.address,
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildImageBanner() {
    return SizedBox(
      height: 300,
      child: widget.post.imagePaths.isNotEmpty
          ? PageView.builder(
              itemCount: widget.post.imagePaths.length,
              itemBuilder: (context, index) => Image.network(
                widget.post.imagePaths[index],
                fit: BoxFit.cover,
              ),
            )
          : Container(
              color: Colors.grey[200],
              child: const Icon(Icons.image, size: 50, color: Colors.grey),
            ),
    );
  }
}
