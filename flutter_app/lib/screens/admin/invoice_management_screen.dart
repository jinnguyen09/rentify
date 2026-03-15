import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:room_rental_app/models/invoice.dart';
import 'package:room_rental_app/screens/admin/admin_invoice_detail_screen.dart';

class InvoiceManagementScreen extends StatefulWidget {
  const InvoiceManagementScreen({super.key});

  @override
  State<InvoiceManagementScreen> createState() => _InvoiceManagementScreenState();
}

class _InvoiceManagementScreenState extends State<InvoiceManagementScreen> {
  String _filterStatus = 'all';
  final TextEditingController _searchController = TextEditingController();

  Map<String, List<Invoice>> groupedInvoices = {};
  Map<String, Map<String, dynamic>> ownerInfo = {};

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quản lý hóa đơn'),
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
                      hintText: 'Tìm người thuê, phòng...',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(width: 12),
                DropdownButton<String>(
                  value: _filterStatus,
                  items: [
                    {'value': 'all', 'label': 'Tất cả'},
                    {'value': 'pending', 'label': 'Chưa thanh toán'},
                    {'value': 'paid', 'label': 'Đã thanh toán'},
                    {'value': 'overdue', 'label': 'Quá hạn'},
                  ].map((e) => DropdownMenuItem(
                        value: e['value'],
                        child: Text(e['label'] as String),
                      )).toList(),
                  onChanged: (val) => setState(() => _filterStatus = val!),
                ),
              ],
            ),
          ),

          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('invoices')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(child: Text('Lỗi tải hóa đơn'));
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                var docs = snapshot.data!.docs;

                if (_filterStatus != 'all') {
                  docs = docs.where((d) => d['status'] == _filterStatus).toList();
                }

                final query = _searchController.text.toLowerCase();
                if (query.isNotEmpty) {
                  docs = docs.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final tenant = (data['tenantName'] ?? '').toString().toLowerCase();
                    final room = (data['roomNumber'] ?? '').toString().toLowerCase();
                    return tenant.contains(query) || room.contains(query);
                  }).toList();
                }

                if (docs.isEmpty) {
                  return const Center(child: Text('Không có hóa đơn'));
                }

                groupedInvoices.clear();
                ownerInfo.clear();

                for (var doc in docs) {
                  final invoice = Invoice.fromMap(doc.data() as Map<String, dynamic>, doc.id);
                  groupedInvoices.putIfAbsent(invoice.landlordId, () => []);
                  groupedInvoices[invoice.landlordId]!.add(invoice);
                }

                return FutureBuilder(
                  future: _loadOwnerInfo(groupedInvoices.keys.toList()),
                  builder: (context, _) {
                    return ListView(
                      children: groupedInvoices.entries.map((entry) {
                        final owner = ownerInfo[entry.key] ??
                            {'name': 'Chủ trọ', 'avatar': null};

                        return ExpansionTile(
                          leading: CircleAvatar(
                            backgroundImage: owner['avatar'] != null
                                ? NetworkImage(owner['avatar'])
                                : null,
                            child: owner['avatar'] == null
                                ? const Icon(Icons.person)
                                : null,
                          ),
                          title: Text(owner['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('${entry.value.length} hóa đơn'),
                          children: entry.value.map(_invoiceTile).toList(),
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

  Widget _invoiceTile(Invoice invoice) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.orange.shade100,
          child: Text(invoice.tenantName[0].toUpperCase()),
        ),
        title: Text(invoice.tenantName, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Phòng: ${invoice.roomNumber ?? invoice.roomId}'),
            Text(
              'Tổng tiền: ${NumberFormat.currency(locale: 'vi', symbol: 'đ').format(invoice.totalAmount)}',
            ),
            Text(
              'Hạn: ${DateFormat('dd/MM/yyyy').format(invoice.dueDate)}',
            ),
            Chip(
              label: Text(
                _statusText(invoice.status),
                style: const TextStyle(color: Colors.white, fontSize: 11),
              ),
              backgroundColor: _statusColor(invoice.status),
            ),
          ],
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AdminInvoiceDetailScreen(invoice: invoice),
          ),
        ),
      ),
    );
  }

  Future<void> _loadOwnerInfo(List<String> ids) async {
    for (var id in ids) {
      if (ownerInfo.containsKey(id)) continue;
      final doc = await FirebaseFirestore.instance.collection('users').doc(id).get();
      if (doc.exists) {
        ownerInfo[id] = {
          'name': doc['name'] ?? 'Chủ trọ',
          'avatar': doc['avatar'],
        };
      }
    }
  }

  String _statusText(String s) {
    switch (s) {
      case 'pending': return 'Chưa thanh toán';
      case 'paid': return 'Đã thanh toán';
      case 'overdue': return 'Quá hạn';
      default: return 'Không rõ';
    }
  }

  Color _statusColor(String s) {
    switch (s) {
      case 'paid': return Colors.green;
      case 'pending': return Colors.orange;
      case 'overdue': return Colors.red;
      default: return Colors.blueGrey;
    }
  }
}
