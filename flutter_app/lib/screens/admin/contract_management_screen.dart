import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:room_rental_app/models/contract.dart';
import 'contract_detail_screen.dart';

class ContractManagementScreen extends StatefulWidget {
  const ContractManagementScreen({super.key});

  @override
  State<ContractManagementScreen> createState() => _AdminContractManagementScreenState();
}

class _AdminContractManagementScreenState extends State<ContractManagementScreen> {
  String _filterStatus = 'all';
  final TextEditingController _searchController = TextEditingController();

  Map<String, List<Contract>> groupedContracts = {};
  Map<String, Map<String, dynamic>> ownerInfo = {};

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quản lý hợp đồng'),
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
                      hintText: 'Tìm tên người thuê, phòng...',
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
                    {'value': 'active', 'label': 'Đang hiệu lực'},
                    {'value': 'expired', 'label': 'Hết hạn'},
                    {'value': 'terminated', 'label': 'Chấm dứt'},
                  ].map((e) => DropdownMenuItem<String>(value: e['value'] as String, child: Text(e['label'] as String))).toList(),
                  onChanged: (val) => setState(() => _filterStatus = val!),
                ),
              ],
            ),
          ),

          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('contracts').orderBy('createdAt', descending: true).snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) return const Center(child: Text('Lỗi tải dữ liệu'));
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

                var docs = snapshot.data!.docs;

                if (_filterStatus != 'all') {
                  docs = docs.where((doc) => doc['status'] == _filterStatus).toList();
                }

                final query = _searchController.text.toLowerCase();
                if (query.isNotEmpty) {
                  docs = docs.where((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    final tenantName = (data['tenantName'] ?? '').toString().toLowerCase();
                    final roomNumber = (data['roomNumber'] ?? '').toString().toLowerCase();
                    return tenantName.contains(query) || roomNumber.contains(query);
                  }).toList();
                }

                if (docs.isEmpty) {
                  return const Center(child: Text('Không có hợp đồng nào', style: TextStyle(color: Colors.grey)));
                }

                groupedContracts.clear();
                ownerInfo.clear();

                for (var doc in docs) {
                  final data = doc.data() as Map<String, dynamic>;
                  final contract = Contract.fromMap(data, doc.id);
                  final landlordId = contract.landlordId;

                  groupedContracts.putIfAbsent(landlordId, () => []);
                  groupedContracts[landlordId]!.add(contract);
                }

                return FutureBuilder(
                  future: _loadOwnerInfo(groupedContracts.keys.toList()),
                  builder: (context, _) {
                    return ListView(
                      children: groupedContracts.entries.map((entry) {
                        final landlordId = entry.key;
                        final contracts = entry.value;
                        final info = ownerInfo[landlordId] ?? {'name': 'Chủ trọ không xác định', 'avatar': null};

                        return ExpansionTile(
                          leading: CircleAvatar(
                            backgroundImage: info['avatar'] != null ? NetworkImage(info['avatar']) : null,
                            child: info['avatar'] == null ? const Icon(Icons.person) : null,
                          ),
                          title: Text(info['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('${contracts.length} hợp đồng'),
                          children: contracts.map((contract) {
                            return Card(
                              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                              child: ListTile(
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => ContractDetailScreen(contract: contract),
                                  ),
                                ),
                                leading: CircleAvatar(
                                  backgroundColor: Colors.orange.shade100,
                                  child: Text(contract.tenantName[0].toUpperCase()),
                                ),
                                title: Text(contract.tenantName, style: const TextStyle(fontWeight: FontWeight.bold)),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Phòng: ${contract.roomNumber ?? contract.roomId}'),
                                    Text('Tiền thuê: ${NumberFormat.currency(locale: 'vi', symbol: 'đ').format(contract.monthlyRent)}/tháng'),
                                    Chip(
                                      label: Text(_statusText(contract.status), style: const TextStyle(color: Colors.white, fontSize: 11)),
                                      backgroundColor: _statusColor(contract.status),
                                    ),
                                  ],
                                ),
                                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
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

  Future<void> _loadOwnerInfo(List<String> ownerIds) async {
    for (var id in ownerIds) {
      if (id == 'unknown') continue;
      try {
        final doc = await FirebaseFirestore.instance.collection('users').doc(id).get();
        if (doc.exists) {
          final data = doc.data()!;
          ownerInfo[id] = {
            'name': data['name'] ?? 'Chủ trọ',
            'avatar': data['avatar'],
          };
        }
      } catch (e) {
        ownerInfo[id] = {'name': 'Chủ trọ không xác định', 'avatar': null};
      }
    }
  }

  String _statusText(String status) {
    switch (status) {
      case 'active': return 'Đang hiệu lực';
      case 'expired': return 'Hết hạn';
      case 'terminated': return 'Chấm dứt';
      default: return 'Không rõ';
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'active': return Colors.green;
      case 'expired': return Colors.orange;
      case 'terminated': return Colors.red;
      default: return Colors.grey;
    }
  }
}