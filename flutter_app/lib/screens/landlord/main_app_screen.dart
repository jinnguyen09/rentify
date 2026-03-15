import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:room_rental_app/providers/user_provider.dart';
import 'package:room_rental_app/screens/landlord/room_search_map_screen.dart';
import 'package:room_rental_app/screens/message/message_screen.dart';
import 'package:room_rental_app/screens/landlord/home_screen.dart';
import 'package:room_rental_app/screens/landlord/profile_screen.dart';

class LandlordMainAppScreen extends StatefulWidget {
  const LandlordMainAppScreen({super.key});

  @override
  State<LandlordMainAppScreen> createState() => _MainAppScreenState();
}

class _MainAppScreenState extends State<LandlordMainAppScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const LandlordHomeScreen(),
    const RoomSearchMapScreen(),
    const MessageScreen(),
    const ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      Provider.of<UserProvider>(context, listen: false).loadCurrentUser();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: _screens),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _currentIndex,
        selectedItemColor: Colors.red,
        unselectedItemColor: Colors.grey,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Trang chủ'),
          BottomNavigationBarItem(icon: Icon(Icons.map), label: 'Bản đồ'),
          BottomNavigationBarItem(icon: Icon(Icons.message), label: 'Tin nhắn'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Cá nhân'),
        ],
      ),
    );
  }
}
