import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:room_rental_app/models/conversation.dart';
import 'package:room_rental_app/screens/message/chat_detail_screen.dart';
import 'package:room_rental_app/screens/user/profile/other_profile_screen.dart';

class MessageScreen extends StatefulWidget {
  const MessageScreen({super.key});

  @override
  State<MessageScreen> createState() => _MessageScreenState();
}

class _MessageScreenState extends State<MessageScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchText = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _formatTime(DateTime time) {
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  Widget _buildAvatarWithStatus(
    String avatarUrl,
    String displayName,
    bool isOnline, {
    double radius = 24,
  }) {
    return Stack(
      children: [
        CircleAvatar(
          radius: radius,
          backgroundColor: Colors.grey.shade200,
          backgroundImage: (avatarUrl.isNotEmpty)
              ? NetworkImage(avatarUrl)
              : null,
          child: avatarUrl.isEmpty
              ? Text(
                  displayName.isNotEmpty ? displayName[0].toUpperCase() : '?',
                )
              : null,
        ),
        Positioned(
          right: 0,
          bottom: 0,
          child: Container(
            width: radius * 0.5,
            height: radius * 0.5,
            decoration: BoxDecoration(
              color: isOnline ? Colors.green : Colors.grey,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Vui lòng đăng nhập để xem tin nhắn')),
      );
    }
    final String currentUserId = user.uid;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Tin nhắn'),
          centerTitle: true,
          elevation: 0,
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Tin nhắn'),
              Tab(text: 'Danh bạ'),
              Tab(text: 'Lời mời'),
            ],
          ),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: 'Tìm kiếm...',
                  filled: true,
                  fillColor: Colors.grey.shade100,
                  contentPadding: const EdgeInsets.symmetric(vertical: 0),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                ),
                onChanged: (value) {
                  setState(() => _searchText = value);
                },
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: TabBarView(
                children: [
                  _buildMessagesTab(currentUserId),
                  _buildContactsTab(currentUserId),
                  _buildRequestsTab(currentUserId),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessagesTab(String currentUserId) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(currentUserId)
          .collection('conversations')
          .orderBy('lastMessageTime', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data?.docs ?? [];
        final allConversations = docs
            .map((doc) => Conversation.fromFirestore(doc))
            .toList();
        final filtered = allConversations
            .where(
              (c) => c.name.toLowerCase().contains(
                _searchText.toLowerCase().trim(),
              ),
            )
            .toList();

        if (filtered.isEmpty)
          return const Center(child: Text('Chưa có cuộc trò chuyện nào'));

        return ListView.separated(
          itemCount: filtered.length,
          separatorBuilder: (_, __) =>
              Divider(height: 1, color: Colors.grey.shade300),
          itemBuilder: (context, index) {
            final c = filtered[index];
            return Slidable(
              key: ValueKey(c.id),
              endActionPane: ActionPane(
                motion: const ScrollMotion(),
                children: [
                  SlidableAction(
                    onPressed: (ctx) async {
                      await FirebaseFirestore.instance
                          .collection('users')
                          .doc(currentUserId)
                          .collection('conversations')
                          .doc(c.id)
                          .update({'unread': 1});
                    },
                    backgroundColor: Colors.orange,
                    icon: Icons.markunread,
                    label: 'Chưa đọc',
                  ),
                  SlidableAction(
                    onPressed: (ctx) async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Xoá cuộc trò chuyện'),
                          content: Text(
                            'Xoá lịch sử trò chuyện với "${c.name}"?',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: const Text('Huỷ'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, true),
                              child: const Text(
                                'Xoá',
                                style: TextStyle(color: Colors.red),
                              ),
                            ),
                          ],
                        ),
                      );
                      if (confirm == true) {
                        await FirebaseFirestore.instance
                            .collection('users')
                            .doc(currentUserId)
                            .collection('conversations')
                            .doc(c.id)
                            .delete();
                      }
                    },
                    backgroundColor: Colors.red,
                    icon: Icons.delete,
                    label: 'Xoá',
                  ),
                ],
              ),
              child: ListTile(
                onTap: () {
                  FirebaseFirestore.instance
                      .collection('users')
                      .doc(currentUserId)
                      .collection('conversations')
                      .doc(c.id)
                      .update({'unread': 0});

                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ChatDetailScreen(
                        userName: c.name,
                        conversationId: c.id,
                        peerId: c.peerId,
                      ),
                    ),
                  );
                },
                leading: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection('users')
                      .doc(c.peerId)
                      .snapshots(),
                  builder: (context, userSnap) {
                    bool isOnline = false;
                    String avatar = c.avatarUrl;
                    if (userSnap.hasData && userSnap.data!.exists) {
                      isOnline = userSnap.data!.data()?['isOnline'] ?? false;
                      avatar = userSnap.data!.data()?['avatar'] ?? avatar;
                    }
                    return _buildAvatarWithStatus(avatar, c.name, isOnline);
                  },
                ),
                title: Text(
                  c.name,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  c.lastMessage,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: c.unread > 0
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                ),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _formatTime(c.time),
                      style: const TextStyle(fontSize: 12),
                    ),
                    if (c.unread > 0)
                      Container(
                        margin: const EdgeInsets.only(top: 4),
                        padding: const EdgeInsets.all(5),
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          '${c.unread}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildContactsTab(String currentUserId) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(currentUserId)
          .collection('contacts')
          .orderBy('name')
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());

        final docs = snapshot.data!.docs;
        final filtered = docs.where((doc) {
          final name = (doc.data()['name'] as String?) ?? '';
          return name.toLowerCase().contains(_searchText.toLowerCase());
        }).toList();

        if (filtered.isEmpty)
          return const Center(child: Text('Chưa có danh bạ'));

        return ListView.separated(
          itemCount: filtered.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final data = filtered[index].data();
            final peerId = data['peerId'] ?? '';
            final name = data['name'] ?? 'Người dùng';
            final avatar = data['avatar'] ?? '';

            return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(peerId)
                  .snapshots(),
              builder: (context, userSnap) {
                bool isOnline = false;
                if (userSnap.hasData && userSnap.data!.exists) {
                  isOnline = userSnap.data!.data()?['isOnline'] ?? false;
                }
                return ListTile(
                  leading: _buildAvatarWithStatus(avatar, name, isOnline),
                  title: Text(name),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => OtherProfileScreen(userId: peerId),
                    ),
                  ),
                  trailing: IconButton(
                    icon: const Icon(
                      Icons.chat_bubble_outline,
                      color: Colors.orange,
                    ),
                    onPressed: () async {
                      final convoId = await _createConversationForUsers(
                        currentUserId,
                        peerId,
                        name,
                        avatar,
                      );
                      if (mounted) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ChatDetailScreen(
                              userName: name,
                              conversationId: convoId,
                              peerId: peerId,
                            ),
                          ),
                        );
                      }
                    },
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildRequestsTab(String currentUserId) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(currentUserId)
          .collection('friend_requests')
          .orderBy('sentAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        final docs = snapshot.data!.docs;
        if (docs.isEmpty)
          return const Center(child: Text('Không có lời mời kết bạn'));

        return ListView.separated(
          itemCount: docs.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final data = docs[index].data();
            final fromId = data['from'] ?? '';
            final name = data['name'] ?? 'Người dùng';
            final avatar = data['avatar'] ?? '';

            return ListTile(
              leading: _buildAvatarWithStatus(avatar, name, false),
              title: Text(name),
              subtitle: const Text('Đã gửi lời mời kết bạn'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.check, color: Colors.green),
                    onPressed: () => _acceptFriendRequest(
                      currentUserId,
                      docs[index].id,
                      fromId,
                      name,
                      avatar,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.red),
                    onPressed: () => docs[index].reference.delete(),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _acceptFriendRequest(
    String currentUserId,
    String requestDocId,
    String fromUserId,
    String name,
    String avatar,
  ) async {
    final firestore = FirebaseFirestore.instance;
    final mySnap = await firestore.collection('users').doc(currentUserId).get();
    final myData = mySnap.data() ?? {};

    final batch = firestore.batch();
    batch.set(
      firestore
          .collection('users')
          .doc(currentUserId)
          .collection('contacts')
          .doc(fromUserId),
      {
        'peerId': fromUserId,
        'name': name,
        'avatar': avatar,
        'createdAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
    batch.set(
      firestore
          .collection('users')
          .doc(fromUserId)
          .collection('contacts')
          .doc(currentUserId),
      {
        'peerId': currentUserId,
        'name': myData['name'] ?? '',
        'avatar': myData['avatar'] ?? '',
        'createdAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
    batch.delete(
      firestore
          .collection('users')
          .doc(currentUserId)
          .collection('friend_requests')
          .doc(requestDocId),
    );

    await batch.commit();
    await _createConversationForUsers(
      currentUserId,
      fromUserId,
      name,
      avatar,
      meName: myData['name'],
      meAvatar: myData['avatar'],
    );

    if (mounted)
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Đã chấp nhận lời mời')));
  }

  Future<String> _createConversationForUsers(
    String meId,
    String peerId,
    String peerName,
    String peerAvatar, {
    String? meName,
    String? meAvatar,
  }) async {
    final ids = [meId, peerId]..sort();
    final convoId = ids.join('_');
    final now = FieldValue.serverTimestamp();
    final firestore = FirebaseFirestore.instance;

    String finalMeName = meName ?? '';
    String finalMeAvatar = meAvatar ?? '';
    if (finalMeName.isEmpty) {
      final myDoc = await firestore.collection('users').doc(meId).get();
      finalMeName = myDoc.data()?['name'] ?? 'Người dùng';
      finalMeAvatar = myDoc.data()?['avatar'] ?? '';
    }

    await firestore
        .collection('users')
        .doc(meId)
        .collection('conversations')
        .doc(convoId)
        .set({
          'id': convoId,
          'peerId': peerId,
          'peerName': peerName,
          'peerAvatarUrl': peerAvatar,
          'lastMessage': 'Các bạn đã trở thành bạn bè',
          'lastMessageTime': now,
          'unread': 0,
        }, SetOptions(merge: true));

    await firestore
        .collection('users')
        .doc(peerId)
        .collection('conversations')
        .doc(convoId)
        .set({
          'id': convoId,
          'peerId': meId,
          'peerName': finalMeName,
          'peerAvatarUrl': finalMeAvatar,
          'lastMessage': 'Các bạn đã trở thành bạn bè',
          'lastMessageTime': now,
          'unread': 1,
        }, SetOptions(merge: true));

    return convoId;
  }
}
