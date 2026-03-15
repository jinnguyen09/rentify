import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:room_rental_app/models/contract.dart';

class ContractDetailScreen extends StatelessWidget {
  final Contract contract;
  const ContractDetailScreen({super.key, required this.contract});

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');

    return Scaffold(
      appBar: AppBar(
        title: Text('Hợp đồng - ${contract.tenantName}'),
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Thông tin người thuê', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    _infoRow('Họ tên', contract.tenantName),
                    _infoRow('Số điện thoại', contract.tenantPhone),
                    _infoRow('Email', contract.tenantEmail.isEmpty ? 'Chưa cung cấp' : contract.tenantEmail),
                    _infoRow('CMND/CCCD', contract.tenantIdNumber),
                    if (contract.tenantIdImages.isNotEmpty)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Ảnh CMND/CCCD', style: TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            children: contract.tenantIdImages.map((url) => ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(url, width: 150, height: 100, fit: BoxFit.cover),
                            )).toList(),
                          ),
                        ],
                      ),
                    if (contract.additionalMembers.isNotEmpty)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 12),
                          const Text('Thành viên ở chung', style: TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            children: contract.additionalMembers.map((name) => Chip(label: Text(name))).toList(),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Thông tin hợp đồng', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    _infoRow('Phòng', contract.roomNumber ?? contract.roomId),
                    _infoRow('Toà nhà ID', contract.hostelId),
                    _infoRow('Tiền thuê/tháng', currency.format(contract.monthlyRent)),
                    _infoRow('Chu kỳ thanh toán', contract.paymentCycle),
                    _infoRow('Ngày bắt đầu', DateFormat('dd/MM/yyyy').format(contract.startDate)),
                    _infoRow('Ngày kết thúc', DateFormat('dd/MM/yyyy').format(contract.endDate)),
                    _infoRow('Ngày tính tiền từ', DateFormat('dd/MM/yyyy').format(contract.rentStartCalcDate)),
                    if (contract.services.isNotEmpty)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 12),
                          const Text('Dịch vụ đi kèm', style: TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          ...contract.services.map((s) => Text('• ${s['name']} - ${currency.format(s['price'])}')),
                        ],
                      ),
                    if (contract.interiorItems.isNotEmpty)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 12),
                          const Text('Nội thất bàn giao', style: TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            children: contract.interiorItems.map((item) => Chip(label: Text(item))).toList(),
                          ),
                        ],
                      ),
                    if (contract.note.isNotEmpty)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 12),
                          const Text('Ghi chú', style: TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          Text(contract.note),
                        ],
                      ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            const Text('Danh sách hóa đơn', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('invoices')
                  .where('contractId', isEqualTo: contract.id)
                  .orderBy('dueMonth', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

                final invoices = snapshot.data!.docs;

                if (invoices.isEmpty) {
                  return const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('Chưa có hóa đơn nào')));
                }

                return Column(
                  children: invoices.map((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final dueMonth = (data['dueMonth'] as Timestamp).toDate();
                    final total = (data['totalAmount'] ?? 0).toDouble();
                    final status = data['status'] ?? 'unpaid';

                    return Card(
                      child: ListTile(
                        title: Text('Hóa đơn tháng ${DateFormat('MM/yyyy').format(dueMonth)}'),
                        subtitle: Text('Tổng tiền: ${currency.format(total)}'),
                        trailing: Chip(
                          label: Text(_invoiceStatusText(status), style: const TextStyle(color: Colors.white, fontSize: 11)),
                          backgroundColor: _invoiceStatusColor(status),
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(width: 120, child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold))),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  String _invoiceStatusText(String status) {
    switch (status) {
      case 'paid': return 'Đã thanh toán';
      case 'unpaid': return 'Chưa thanh toán';
      case 'overdue': return 'Quá hạn';
      default: return 'Không rõ';
    }
  }

  Color _invoiceStatusColor(String status) {
    switch (status) {
      case 'paid': return Colors.green;
      case 'unpaid': return Colors.orange;
      case 'overdue': return Colors.red;
      default: return Colors.grey;
    }
  }
}