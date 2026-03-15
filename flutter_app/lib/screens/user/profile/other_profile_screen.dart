import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:room_rental_app/screens/message/chat_detail_screen.dart';
import 'package:timeago/timeago.dart' as timeago;

class OtherProfileScreen extends StatefulWidget {
  final String userId;
  const OtherProfileScreen({super.key, required this.userId});

  @override
  State<OtherProfileScreen> createState() => _OtherProfileScreen();
}

class _OtherProfileScreen extends State<OtherProfileScreen> {
  final FirebaseFirestore _fire = FirebaseFirestore.instance;
  final String? _currentUid = FirebaseAuth.instance.currentUser?.uid;

  Future<_RelationStatus> _fetchRelationStatus(String otherId) async {
    if (_currentUid == null) return _RelationStatus.unknown;

    final myContactsDoc = await _fire
        .collection('users')
        .doc(_currentUid)
        .collection('contacts')
        .doc(otherId)
        .get();

    if (myContactsDoc.exists) {
      final blockedDoc = await _fire
          .collection('users')
          .doc(_currentUid)
          .collection('blocks')
          .doc(otherId)
          .get();
      if (blockedDoc.exists) return _RelationStatus.blocked;
      return _RelationStatus.friends;
    }

    final theirRequestsQuery = await _fire
        .collection('users')
        .doc(otherId)
        .collection('friend_requests')
        .where('from', isEqualTo: _currentUid)
        .limit(1)
        .get();
    if (theirRequestsQuery.docs.isNotEmpty) return _RelationStatus.requested;

    final myRequestsQuery = await _fire
        .collection('users')
        .doc(_currentUid)
        .collection('friend_requests')
        .where('from', isEqualTo: otherId)
        .limit(1)
        .get();
    if (myRequestsQuery.docs.isNotEmpty) return _RelationStatus.received;

    final blockedDoc = await _fire
        .collection('users')
        .doc(_currentUid)
        .collection('blocks')
        .doc(otherId)
        .get();
    if (blockedDoc.exists) return _RelationStatus.blocked;

    return _RelationStatus.notFriends;
  }

  Future<void> _sendFriendRequest(String otherId) async {
    if (_currentUid == null) return;

    final myDoc = await _fire.collection('users').doc(_currentUid).get();
    final myName = (myDoc.data()?['name'] ?? '') as String;
    final myAvatar = (myDoc.data()?['avatar'] ?? '') as String;

    final docRef = _fire
        .collection('users')
        .doc(otherId)
        .collection('friend_requests')
        .doc();

    await docRef.set({
      'from': _currentUid,
      'name': myName,
      'avatar': myAvatar,
      'sentAt': FieldValue.serverTimestamp(),
    });

    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Đã gửi lời mời kết bạn')));
      setState(() {});
    }
  }

  String _formatLastSeen(dynamic lastSeen) {
    if (lastSeen == null) return "Ngoại tuyến";
    if (lastSeen is Timestamp) {
      DateTime dateTime = lastSeen.toDate();
      return "Hoạt động ${timeago.format(dateTime, locale: 'vi')}";
    }
    return "Ngoại tuyến";
  }

  Future<void> _acceptFriend(
    String otherId,
    String otherName,
    String otherAvatar,
  ) async {
    if (_currentUid == null) return;

    final myDoc = await _fire.collection('users').doc(_currentUid).get();
    final myName = (myDoc.data()?['name'] ?? '') as String;
    final myAvatar = (myDoc.data()?['avatar'] ?? '') as String;

    final ids = [_currentUid!, otherId]..sort();
    final convoId = ids.join('_');
    final now = FieldValue.serverTimestamp();

    final batch = _fire.batch();

    batch.set(
      _fire
          .collection('users')
          .doc(_currentUid)
          .collection('contacts')
          .doc(otherId),
      {
        'peerId': otherId,
        'name': otherName,
        'avatar': otherAvatar,
        'conversationId': convoId,
        'createdAt': now,
      },
      SetOptions(merge: true),
    );

    batch.set(
      _fire
          .collection('users')
          .doc(otherId)
          .collection('contacts')
          .doc(_currentUid),
      {
        'peerId': _currentUid,
        'name': myName,
        'avatar': myAvatar,
        'conversationId': convoId,
        'createdAt': now,
      },
      SetOptions(merge: true),
    );

    batch.set(
      _fire
          .collection('users')
          .doc(_currentUid)
          .collection('conversations')
          .doc(convoId),
      {
        'id': convoId,
        'peerId': otherId,
        'peerName': otherName,
        'peerAvatarUrl': otherAvatar,
        'lastMessage': 'Các bạn đã trở thành bạn bè',
        'lastMessageTime': now,
        'unread': 0,
      },
      SetOptions(merge: true),
    );

    batch.set(
      _fire
          .collection('users')
          .doc(otherId)
          .collection('conversations')
          .doc(convoId),
      {
        'id': convoId,
        'peerId': _currentUid,
        'peerName': myName,
        'peerAvatarUrl': myAvatar,
        'lastMessage': 'Các bạn đã trở thành bạn bè',
        'lastMessageTime': now,
        'unread': 1,
      },
      SetOptions(merge: true),
    );

    final reqsSnapshot = await _fire
        .collection('users')
        .doc(_currentUid)
        .collection('friend_requests')
        .where('from', isEqualTo: otherId)
        .get();
    for (final d in reqsSnapshot.docs) batch.delete(d.reference);

    await batch.commit();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã chấp nhận lời mời kết bạn')),
      );
      setState(() {});
    }
  }

  Future<void> _removeFriend(String otherId) async {
    if (_currentUid == null) return;
    final batch = _fire.batch();
    batch.delete(
      _fire
          .collection('users')
          .doc(_currentUid)
          .collection('contacts')
          .doc(otherId),
    );
    batch.delete(
      _fire
          .collection('users')
          .doc(otherId)
          .collection('contacts')
          .doc(_currentUid),
    );
    await batch.commit();
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Huỷ kết bạn thành công')));
      setState(() {});
    }
  }

  Future<void> _cancelSentRequest(String otherId) async {
    if (_currentUid == null) return;
    final q = await _fire
        .collection('users')
        .doc(otherId)
        .collection('friend_requests')
        .where('from', isEqualTo: _currentUid)
        .get();
    final batch = _fire.batch();
    for (final d in q.docs) batch.delete(d.reference);
    await batch.commit();
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Đã huỷ lời mời')));
      setState(() {});
    }
  }

  Future<void> _blockUser(String otherId) async {
    if (_currentUid == null) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Chặn người dùng'),
        content: const Text('Bạn có chắc chắn muốn chặn người dùng này?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Huỷ'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Chặn', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    final batch = _fire.batch();
    batch.set(
      _fire
          .collection('users')
          .doc(_currentUid)
          .collection('blocks')
          .doc(otherId),
      {'blockedAt': FieldValue.serverTimestamp()},
    );
    batch.delete(
      _fire
          .collection('users')
          .doc(_currentUid)
          .collection('contacts')
          .doc(otherId),
    );
    batch.delete(
      _fire
          .collection('users')
          .doc(otherId)
          .collection('contacts')
          .doc(_currentUid),
    );
    await batch.commit();
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Đã chặn người dùng')));
      setState(() {});
    }
  }

  Future<void> _unblockUser(String otherId) async {
    if (_currentUid == null) return;
    await _fire
        .collection('users')
        .doc(_currentUid)
        .collection('blocks')
        .doc(otherId)
        .delete();
    setState(() {});
  }

  Widget _buildHeader(
    String name,
    String avatar,
    String phone,
    String gender,
    bool isOnline,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
      decoration: const BoxDecoration(
        color: Colors.red,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      child: Row(
        children: [
          Hero(
            tag: 'user_avatar_${widget.userId}',
            child: Stack(
              children: [
                Container(
                  width: 140,
                  height: 140,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.orange, width: 4),
                    borderRadius: BorderRadius.circular(80),
                  ),
                  child: CircleAvatar(
                    radius: 66,
                    backgroundImage: avatar.isNotEmpty
                        ? NetworkImage(avatar)
                        : const AssetImage('assets/images/avatar_default.png')
                              as ImageProvider,
                    backgroundColor: Colors.white,
                  ),
                ),
                Positioned(
                  right: 8,
                  bottom: 8,
                  child: Container(
                    height: 25,
                    width: 25,
                    decoration: BoxDecoration(
                      color: isOnline ? Colors.green : Colors.grey.shade400,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isOnline ? 'Đang hoạt động' : 'Ngoại tuyến',
                  style: const TextStyle(color: Colors.white70, fontSize: 15),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.phone, color: Colors.white70, size: 18),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        phone.isNotEmpty ? phone : 'Chưa có số điện thoại',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ],
                ),
                if (gender.isNotEmpty)
                  Row(
                    children: [
                      const Icon(Icons.wc, color: Colors.white70, size: 18),
                      const SizedBox(width: 6),
                      Text(
                        gender,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _styledPrimaryButton({
    required String label,
    required VoidCallback onPressed,
    Color? background,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: background ?? Colors.red,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _styledOutlinedButton({
    required String label,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: Colors.grey.shade300),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 16, color: Colors.black87),
        ),
      ),
    );
  }

  String _generateConversationId(String a, String b) {
    final ids = [a, b]..sort();
    return ids.join('_');
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _fire.collection('users').doc(widget.userId).snapshots(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator(color: Colors.red)),
          );
        }
        if (!snap.hasData || !snap.data!.exists) {
          return const Scaffold(
            body: Center(child: Text('Không tìm thấy người dùng')),
          );
        }

        final data = snap.data!.data()!;
        final name = (data['name'] as String?) ?? '';
        final avatar = (data['avatar'] as String?) ?? '';
        final phone = (data['phone'] as String?) ?? '';
        final bio = (data['bio'] as String?) ?? '';
        final gender = (data['gender'] as String?) ?? '';
        final createdAt = (data['createdAt'] as Timestamp?)?.toDate();
        final bool isOnline = data['isOnline'] ?? false;

        return Scaffold(
          backgroundColor: const Color(0xFFF5F5F5),
          appBar: AppBar(
            backgroundColor: Colors.red,
            title: const Text(
              'Trang cá nhân',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            centerTitle: true,
            elevation: 0,
            foregroundColor: Colors.white,
          ),
          body: FutureBuilder<_RelationStatus>(
            future: _fetchRelationStatus(widget.userId),
            builder: (context, relSnap) {
              final relation = relSnap.data ?? _RelationStatus.unknown;

              return ListView(
                children: [
                  _buildHeader(name, avatar, phone, gender, isOnline),
                  const SizedBox(height: 18),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (bio.isNotEmpty) ...[
                          const Text(
                            'Giới thiệu',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          Text(bio),
                          const SizedBox(height: 16),
                        ],
                        if (createdAt != null)
                          Row(
                            children: [
                              const Icon(
                                Icons.calendar_today,
                                color: Colors.grey,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Tham gia: ${createdAt.day}/${createdAt.month}/${createdAt.year}',
                                style: const TextStyle(color: Colors.grey),
                              ),
                            ],
                          ),
                        const SizedBox(height: 24),
                        if (_currentUid != null) ...[
                          // Nút Nhắn tin luôn hiển thị (trừ khi bị chặn)
                          if (relation != _RelationStatus.blocked) ...[
                            _styledPrimaryButton(
                              label: 'Nhắn tin',
                              onPressed: () async {
                                final ids = [_currentUid!, widget.userId]
                                  ..sort();
                                final convoId = ids.join('_');

                                await _fire
                                    .collection('users')
                                    .doc(_currentUid)
                                    .collection('conversations')
                                    .doc(convoId)
                                    .set({
                                      'id': convoId,
                                      'peerId': widget.userId,
                                      'peerName': name,
                                      'peerAvatarUrl': avatar,
                                      'lastMessageTime':
                                          FieldValue.serverTimestamp(),
                                      'unread': 0,
                                    }, SetOptions(merge: true));

                                if (!mounted) return;
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => ChatDetailScreen(
                                      userName: name,
                                      conversationId: convoId,
                                      peerId: widget.userId,
                                    ),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: 10),
                          ],

                          // Các nút quản lý quan hệ khác
                          if (relation == _RelationStatus.notFriends) ...[
                            _styledOutlinedButton(
                              label: 'Thêm bạn',
                              onPressed: () =>
                                  _sendFriendRequest(widget.userId),
                            ),
                          ] else if (relation == _RelationStatus.requested) ...[
                            _styledOutlinedButton(
                              label: 'Đã gửi yêu cầu (Huỷ)',
                              onPressed: () =>
                                  _cancelSentRequest(widget.userId),
                            ),
                          ] else if (relation == _RelationStatus.received) ...[
                            _styledPrimaryButton(
                              label: 'Chấp nhận lời mời',
                              background: Colors.green,
                              onPressed: () =>
                                  _acceptFriend(widget.userId, name, avatar),
                            ),
                          ] else if (relation == _RelationStatus.friends) ...[
                            _styledOutlinedButton(
                              label: 'Bạn bè (Huỷ kết bạn)',
                              onPressed: () async {
                                final confirm = await showDialog<bool>(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    title: const Text('Huỷ kết bạn'),
                                    content: const Text(
                                      'Bạn có chắc muốn huỷ kết bạn?',
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(ctx, false),
                                        child: const Text('Huỷ'),
                                      ),
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(ctx, true),
                                        child: const Text(
                                          'Huỷ kết bạn',
                                          style: TextStyle(color: Colors.red),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                                if (confirm == true)
                                  await _removeFriend(widget.userId);
                              },
                            ),
                          ] else if (relation == _RelationStatus.blocked) ...[
                            _styledOutlinedButton(
                              label: 'Bỏ chặn',
                              onPressed: () => _unblockUser(widget.userId),
                            ),
                          ],

                          if (relation != _RelationStatus.blocked) ...[
                            const SizedBox(height: 10),
                            _styledOutlinedButton(
                              label: 'Chặn',
                              onPressed: () => _blockUser(widget.userId),
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 30),
                  const Center(
                    child: Column(
                      children: [
                        Text(
                          '© 2025 VINHNEST JSC',
                          style: TextStyle(color: Colors.grey, fontSize: 13),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Phiên bản 1.0.0',
                          style: TextStyle(color: Colors.grey, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 30),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

enum _RelationStatus {
  unknown,
  notFriends,
  requested,
  received,
  friends,
  blocked,
}
