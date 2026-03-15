import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/general_notification.dart';
import 'package:room_rental_app/providers/notification_provider.dart';

class NotificationScreen extends StatelessWidget {
  const NotificationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppNotification>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Thông báo'),
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
        actions: [
          if (provider.unreadCount > 0)
            TextButton(
              onPressed: provider.markAllAsRead,
              child: const Text(
                'Đánh dấu tất cả',
                style: TextStyle(color: Colors.white),
              ),
            ),
        ],
      ),
      body: provider.notifications.isEmpty
          ? const _EmptyNotification()
          : ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: _buildGroupedNotifications(provider.notifications),
            ),
    );
  }

  List<Widget> _buildGroupedNotifications(List<GeneralNotification> notifications) {
    final Map<String, List<GeneralNotification>> grouped = {};
    final today = DateFormat('dd/MM/yyyy').format(DateTime.now());

    for (final n in notifications) {
      final key = DateFormat('dd/MM/yyyy').format(n.createdAt);
      grouped.putIfAbsent(key, () => []).add(n);
    }

    final keys = grouped.keys.toList()..sort((a, b) => b.compareTo(a));

    final widgets = <Widget>[];

    for (final key in keys) {
      widgets.add(_sectionTitle(key == today ? 'Hôm nay' : key));
      widgets.addAll(grouped[key]!.map(_notificationTile));
    }

    return widgets;
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Text(
        title,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _notificationTile(GeneralNotification n) {
    return Consumer<AppNotification>(
      builder: (context, provider, _) {
        return InkWell(
          onTap: () {
            if (!n.isRead) provider.markAsRead(n.id);
          },
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: n.isRead ? Colors.white : Colors.orange.shade50,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: n.isRead ? Colors.grey.shade200 : Colors.orange.shade300,
              ),
            ),
            child: Row(
              children: [
                _buildIcon(n),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        n.title,
                        style: TextStyle(
                          fontWeight: n.isRead ? FontWeight.w500 : FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(n.content),
                      const SizedBox(height: 6),
                      Text(
                        DateFormat('HH:mm dd/MM/yyyy').format(n.createdAt),
                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                if (!n.isRead)
                  const CircleAvatar(radius: 4, backgroundColor: Colors.red),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildIcon(GeneralNotification n) {
    IconData icon = Icons.notifications;
    Color color = Colors.orange;

    switch (n.type) {
      case 'payment_reminder':
        icon = Icons.payment;
        break;
      case 'payment_success':
        icon = Icons.check_circle;
        color = Colors.green;
        break;
      case 'report':
        icon = Icons.flag;
        color = Colors.red;
        break;
      case 'system':
        icon = Icons.info;
        color = Colors.blue;
        break;
    }

    return CircleAvatar(
      backgroundColor: color.withValues(alpha: 0.15),
      child: Icon(icon, color: color),
    );
  }
}


class _EmptyNotification extends StatelessWidget {
  const _EmptyNotification();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.notifications_none_outlined,
              size: 100,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 24),
            Text(
              'Chưa có thông báo nào',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade700,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Khi có thông báo mới từ hệ thống,\nchúng sẽ xuất hiện tại đây',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
