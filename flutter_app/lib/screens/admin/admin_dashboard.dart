import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart'; 
import 'package:room_rental_app/screens/admin/invoice_management_screen.dart';
import 'package:room_rental_app/screens/admin/manage_users_screen.dart'; 
import 'package:room_rental_app/screens/admin/post_management_screen.dart';
import 'package:room_rental_app/screens/admin/contract_management_screen.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final User? currentUser = FirebaseAuth.instance.currentUser;

  int _selectedIndex = 0; 

  String _selectedPeriod = 'Tháng';

  int totalUsers = 0;
  int totalRooms = 0;
  int totalContracts = 0;
  int totalInvoices = 0;

  List<BarChartGroupData> chartData = [];
  bool isLoading = true;

  final List<Widget> _pages = [
    const DashboardHome(),                    
    const ManageUsersScreen(),                
    const PostManagementScreen(),
    const ContractManagementScreen(),
    const InvoiceManagementScreen(),
    const Center(child: Text('Báo cáo vi phạm\n(Sắp hoàn thiện)', style: TextStyle(fontSize: 24))),
    const Center(child: Text('Gửi thông báo\n(Sắp hoàn thiện)', style: TextStyle(fontSize: 24))),
    const Center(child: Text('Thống kê chi tiết\n(Sắp hoàn thiện)', style: TextStyle(fontSize: 24))),
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => isLoading = true);
    try {
      final usersSnap = await _firestore.collection('users').get();
      totalUsers = usersSnap.size;

      final roomsSnap = await _firestore.collectionGroup('rooms').get();
      totalRooms = roomsSnap.size;

      final contractsSnap = await _firestore.collection('contracts').get();
      totalContracts = contractsSnap.size;

      final invoicesSnap = await _firestore.collection('invoices').get();
      totalInvoices = invoicesSnap.size;

      await _loadChartData();
      setState(() => isLoading = false);
    } catch (e) {
      debugPrint('Lỗi load data: $e');
      setState(() => isLoading = false);
    }
  }

  Future<void> _loadChartData() async {
    final now = DateTime.now();
    chartData = [];

    if (_selectedPeriod == 'Tháng') {
      for (int i = 11; i >= 0; i--) {
        final month = DateTime(now.year, now.month - i);
        final start = DateTime(month.year, month.month, 1);
        final end = DateTime(month.year, month.month + 1, 0);

        final roomsSnap = await _firestore
            .collectionGroup('rooms')
            .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
            .where('createdAt', isLessThanOrEqualTo: Timestamp.fromDate(end))
            .get();

        chartData.add(BarChartGroupData(
          x: i,
          barRods: [BarChartRodData(toY: roomsSnap.size.toDouble(), color: Colors.orange)],
        ));
      }
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final bool isWideScreen = MediaQuery.of(context).size.width > 1100;

    return Scaffold(
      body: Row(
        children: [
          if (isWideScreen) _buildSidebar(),
          Expanded(
            child: Column(
              children: [
                _buildTopBar(),
                Expanded(
                  child: IndexedStack(
                    index: _selectedIndex,
                    children: _pages,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      drawer: isWideScreen ? null : _buildSidebar(),
    );
  }

  Widget _buildSidebar() {
    return Container(
      width: 280,
      color: const Color(0xFF1E293B),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            child: const Text(
              'Admin Panel',
              style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: ListView(
              children: [
                _menuItem(Icons.dashboard, 'Tổng quan', 0),

                _menuItem(Icons.people, 'Quản lý người dùng', 1),

                StreamBuilder<int>(
                  stream: pendingPostCount(),
                  builder: (context, snapshot) {
                    final count = snapshot.data ?? 0;
                    return _menuItem(
                      Icons.home_work,
                      'Quản lý tin đăng',
                      2,
                      badgeCount: count,
                    );
                  },
                ),

                _menuItem(Icons.description, 'Quản lý hợp đồng', 3),
                _menuItem(Icons.inventory_outlined, 'Quản lý hoá đơn', 4),

                _menuItem(Icons.flag, 'Báo cáo vi phạm', 5),
                _menuItem(Icons.notifications_active, 'Gửi thông báo', 6),
                _menuItem(Icons.bar_chart, 'Thống kê chi tiết', 7),
              ],
            ),
          ),

          ListTile(
            leading: const Icon(Icons.logout, color: Colors.white),
            title: const Text('Đăng xuất', style: TextStyle(color: Colors.white)),
            onTap: () => FirebaseAuth.instance.signOut(),
          ),
        ],
      ),
    );
  }

  Widget _menuItem(
    IconData icon,
    String title,
    int index, {
    int badgeCount = 0,
  }) {
    final bool isSelected = _selectedIndex == index;

    return ListTile(
      leading: Stack(
        clipBehavior: Clip.none,
        children: [
          Icon(
            icon,
            color: isSelected ? Colors.orange : Colors.white70,
          ),

          if (badgeCount > 0)
            Positioned(
              right: -2,
              top: -2,
              child: Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
              ),
            ),
        ],
      ),
      title: Text(
        title,
        style: TextStyle(
          color: isSelected ? Colors.orange : Colors.white,
        ),
      ),
      selected: isSelected,
      selectedTileColor: Colors.orange.withAlpha(35),
      onTap: () {
        setState(() => _selectedIndex = index);
      },
    );
  }

  Stream<int> pendingPostCount() {
    return FirebaseFirestore.instance
        .collection('posts')
        .where('approvalStatus', isEqualTo: 'pending')
        .snapshots()
        .map((snap) => snap.size);
  }

  Widget _buildTopBar() {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 1,
      title: Row(
        children: [
          Expanded(
            child: Container(
              height: 40,
              decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(20)),
              child: const TextField(
                decoration: InputDecoration(
                  hintText: 'Tìm kiếm người dùng, tin đăng...',
                  prefixIcon: Icon(Icons.search),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                ),
              ),
            ),
          ),
          const SizedBox(width: 20),
          Stack(
            children: [
              IconButton(icon: const Icon(Icons.notifications_outlined, size: 28), onPressed: () {}),
              Positioned(
                right: 8,
                top: 8,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                  child: const Text('3', style: TextStyle(color: Colors.white, fontSize: 12)),
                ),
              ),
            ],
          ),
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundImage: currentUser?.photoURL != null
                    ? NetworkImage(currentUser!.photoURL!)
                    : const AssetImage('assets/default_avatar.png') as ImageProvider,
              ),
              const SizedBox(width: 8),
              Text(currentUser?.displayName ?? 'Admin', style: const TextStyle(color: Colors.black87)),
            ],
          ),
        ],
      ),
    );
  }
}

class DashboardHome extends StatefulWidget {
  const DashboardHome({super.key});

  @override
  State<DashboardHome> createState() => _DashboardHomeState();
}

class _DashboardHomeState extends State<DashboardHome> {
  int totalUsers = 0;
  int totalLandlords = 0;
  int totalTenants = 0;
  int newUsersThisMonth = 0;

  double chartMaxY = 0;

  List<PieChartSectionData> pieSections = [];
  List<BarChartGroupData> barGroups = [];
  List<String> monthLabels = [];

  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserStats();
  }

  Future<void> _loadUserStats() async {
    setState(() => isLoading = true);

    try {
      final usersSnap = await FirebaseFirestore.instance.collection('users').get();

      int landlords = 0;
      int tenants = 0;
      int newThisMonth = 0;

      final now = DateTime.now();
      final startOfMonth = DateTime(now.year, now.month, 1);

      final Map<String, int> monthlyNewUsers = {};

      for (var doc in usersSnap.docs) {
        final data = doc.data();
        final roleRaw = (data['role'] ?? 'tenant').toString().toLowerCase();
        final Timestamp? createdAtTs = data['createdAt'] as Timestamp?;
        final DateTime createdAt = createdAtTs?.toDate() ?? DateTime.now();

        if (roleRaw.contains('landlord')) {
          landlords++;
        } else {
          tenants++; 
        }

        if (createdAt.isAfter(startOfMonth.subtract(const Duration(days: 1)))) {
          newThisMonth++;
        }

        final monthKey = DateFormat('MM/yyyy').format(createdAt);
        monthlyNewUsers[monthKey] = (monthlyNewUsers[monthKey] ?? 0) + 1;
      }

      totalUsers = usersSnap.size;
      totalLandlords = landlords;
      totalTenants = tenants;
      newUsersThisMonth = newThisMonth;

      pieSections = [];

      if (landlords > 0) {
        pieSections.add(
          PieChartSectionData(
            value: landlords.toDouble(),
            title: '$landlords\nChủ trọ',
            color: Colors.orange,
            radius: 60,
            titleStyle: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        );
      }

      if (tenants > 0) {
        pieSections.add(
          PieChartSectionData(
            value: tenants.toDouble(),
            title: '$tenants\nNgười thuê',
            color: Colors.blue,
            radius: 60,
            titleStyle: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        );
      }

      monthLabels = [];
      barGroups = [];


      int maxValue = 0;

      for (int i = 0; i < 12; i++) {
        final date = DateTime(now.year, now.month - (11 - i));
        final label = DateFormat('MM/yyyy').format(date);

        monthLabels.add(label);

        final count = monthlyNewUsers[label] ?? 0;
        if (count > maxValue) maxValue = count;

        barGroups.add(
          BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(
                toY: count.toDouble(),
                width: 14,
                color: Colors.orange,
                borderRadius: BorderRadius.circular(4),
              ),
            ],
          ),
        );
      }

      chartMaxY = ((maxValue / 100).ceil() * 100 + 100).toDouble();

      setState(() => isLoading = false);
    } catch (e) {
      debugPrint('Lỗi load thống kê người dùng: $e');
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Tổng quan hệ thống', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
          const SizedBox(height: 24),

          const SizedBox(height: 60),

          const Text(
            'Thống kê người dùng',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const Divider(height: 30, thickness: 1),

          if (isLoading)
            const Center(child: CircularProgressIndicator(color: Colors.orange))
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth > 900;

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: isWide ? 2 : 1,
                        childAspectRatio: 2.4,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        children: [
                          _buildStatCard(
                            'Tổng người dùng',
                            totalUsers.toString(),
                            Icons.people,
                            Colors.purple,
                          ),
                          _buildStatCard(
                            'Chủ trọ',
                            totalLandlords.toString(),
                            Icons.business,
                            Colors.orange,
                          ),
                          _buildStatCard(
                            'Người thuê',
                            totalTenants.toString(),
                            Icons.person,
                            Colors.blue,
                          ),
                          _buildStatCard(
                            'Mới tháng này',
                            newUsersThisMonth.toString(),
                            Icons.person_add,
                            Colors.green,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 32),

                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const Text(
                            'Phân bố vai trò người dùng',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            height: 300,
                            child: pieSections.isEmpty
                                ? const Center(
                                    child: Text(
                                      'Chưa có dữ liệu người dùng',
                                      style: TextStyle(color: Colors.grey),
                                    ),
                                  )
                                : PieChart(
                                    PieChartData(
                                      sections: pieSections,
                                      centerSpaceRadius: 55,
                                      sectionsSpace: 4,
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),


            const SizedBox(height: 50),

            const Text('Người dùng mới (12 tháng gần nhất)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            SizedBox(
              height: 320,
              child: barGroups.isEmpty
                  ? const Center(child: Text('Chưa có dữ liệu', style: TextStyle(color: Colors.grey)))
                  : BarChart(
                      BarChartData(
                        maxY: chartMaxY, 
                        barGroups: barGroups,
                        gridData: FlGridData(
                          show: true,
                          drawVerticalLine: false,
                        ),
                        borderData: FlBorderData(
                          show: true,
                          border: const Border(
                            bottom: BorderSide(color: Colors.black26),
                            left: BorderSide(color: Colors.black12),
                            right: BorderSide.none,
                            top: BorderSide.none,
                          ),
                        ),
                        titlesData: FlTitlesData(
                          topTitles: AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          rightTitles: AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (value, meta) {
                                final index = value.toInt();
                                if (index < 0 || index >= monthLabels.length) {
                                  return const SizedBox.shrink();
                                }
                                return Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Text(
                                    monthLabels[index],
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                );
                              },
                            ),
                          ),
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              interval: 100,
                              reservedSize: 40,
                              getTitlesWidget: (value, meta) {
                                if (value % 100 != 0) return const SizedBox.shrink();
                                return Text(
                                  value.toInt().toString(),
                                  style: const TextStyle(fontSize: 11),
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                    )

            ),
            const SizedBox(height: 80),
          ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha:0.3)),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha:0.05), blurRadius: 12, offset: const Offset(0, 6)),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(height: 12),
          Text(title, style: TextStyle(fontSize: 14, color: color.withValues(alpha:0.9))),
          const SizedBox(height: 8),
          Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }
}