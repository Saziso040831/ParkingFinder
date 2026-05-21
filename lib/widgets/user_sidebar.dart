import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../screens/login_screen.dart';
import '../screens/my_bookings_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/feedback_screen.dart';
import '../screens/announcements_screen.dart';
import '../screens/find_my_car_screen.dart';
import '../screens/parking_slots_screen.dart';
import '../screens/analytics_dashboard_screen.dart';
import '../screens/main_app_screen.dart';
import '../models/campus.dart';

class UserSidebar extends StatefulWidget {
  final Widget child;
  const UserSidebar({super.key, required this.child});

  @override
  State<UserSidebar> createState() => _UserSidebarState();
}

class _UserSidebarState extends State<UserSidebar> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  Future<void> _logout(BuildContext context) async {
    await FirebaseAuth.instance.signOut();
    if (context.mounted) {
      // Clear all routes and go to login
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  void _goToScreen(Widget screen) {
    Navigator.pop(context); // Close drawer
    // Use pushAndRemoveUntil to clear the stack and prevent duplicate screens
    Navigator.pushAndRemoveUntil(
      context, 
      MaterialPageRoute(builder: (context) => screen),
      (route) => false,
    );
  }

  void _bookSlot() {
    Navigator.pop(context);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Select Campus'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.business, color: Colors.blue),
              title: const Text('Steve Biko Campus'),
              onTap: () {
                Navigator.pop(context);
                final campus = Campus.getAllCampuses().firstWhere((c) => c.displayName == 'Steve Biko Campus');
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => ParkingSlotsScreen(campus: campus)),
                  (route) => false,
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.school, color: Colors.purple),
              title: const Text('ML Sultan Campus'),
              onTap: () {
                Navigator.pop(context);
                final campus = Campus.getAllCampuses().firstWhere((c) => c.displayName == 'ML Sultan Campus');
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => ParkingSlotsScreen(campus: campus)),
                  (route) => false,
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.location_city, color: Colors.teal),
              title: const Text('Ritson Campus'),
              onTap: () {
                Navigator.pop(context);
                final campus = Campus.getAllCampuses().firstWhere((c) => c.displayName == 'Ritson Campus');
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => ParkingSlotsScreen(campus: campus)),
                  (route) => false,
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.location_city, color: Colors.orange),
              title: const Text('City Campus'),
              onTap: () {
                Navigator.pop(context);
                final campus = Campus.getAllCampuses().firstWhere((c) => c.displayName == 'City Campus');
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => ParkingSlotsScreen(campus: campus)),
                  (route) => false,
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.factory, color: Colors.brown),
              title: const Text('Brickfield Campus'),
              onTap: () {
                Navigator.pop(context);
                final campus = Campus.getAllCampuses().firstWhere((c) => c.displayName == 'Brickfield Campus');
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => ParkingSlotsScreen(campus: campus)),
                  (route) => false,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user?.uid)
          .snapshots(),
      builder: (context, snapshot) {
        final userData = snapshot.data?.data() as Map<String, dynamic>?;
        final name = userData?['name'] ?? 'User';
        final surname = userData?['surname'] ?? '';
        final email = user?.email ?? '';
        
        return Scaffold(
          key: _scaffoldKey,
          appBar: AppBar(
            title: const Text('ParkEase'),
            backgroundColor: Colors.blue.shade700,
            foregroundColor: Colors.white,
            leading: IconButton(
              icon: const Icon(Icons.menu),
              onPressed: () => _scaffoldKey.currentState?.openDrawer(),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Center(
                  child: Text(
                    email.split('@')[0],
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.logout),
                onPressed: () => _logout(context),
              ),
            ],
          ),
          drawer: Drawer(
            child: Container(
              color: Colors.blue.shade900,
              width: 280,
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    color: Colors.blue.shade800,
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 35,
                          backgroundColor: Colors.white,
                          child: Text(
                            name.isNotEmpty ? name[0].toUpperCase() : 'U',
                            style: const TextStyle(fontSize: 35, fontWeight: FontWeight.bold, color: Colors.blue),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '$name $surname',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                        Text(
                          email,
                          style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.7)),
                        ),
                      ],
                    ),
                  ),
                  
                  Expanded(
                    child: ListView(
                      padding: EdgeInsets.zero,
                      children: [
                        _buildMenuItem(Icons.dashboard, 'Dashboard', () {
                          _goToScreen(const MainAppScreen());
                        }),
                        _buildMenuItem(Icons.book_online, 'My Bookings', () {
                          _goToScreen(const MyBookingsScreen());
                        }),
                        _buildMenuItem(Icons.directions_car, 'Find My Car', () {
                          _goToScreen(const FindMyCarScreen());
                        }),
                        _buildMenuItem(Icons.local_parking, 'Book a Slot', () {
                          _bookSlot();
                        }),
                        _buildMenuItem(Icons.feedback, 'Feedback', () {
                          _goToScreen(const FeedbackScreen());
                        }),
                        _buildMenuItem(Icons.announcement, 'Announcements', () {
                          _goToScreen(const AnnouncementsScreen());
                        }),
                        _buildMenuItem(Icons.insights, 'Smart Analytics', () {
                          _goToScreen(const AnalyticsDashboardScreen());
                        }),
                        _buildMenuItem(Icons.person, 'Profile', () {
                          _goToScreen(const ProfileScreen());
                        }),
                        const Divider(color: Colors.white24, height: 30),
                        _buildMenuItem(Icons.logout, 'Logout', () {
                          _logout(context);
                        }, color: Colors.red),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          body: widget.child,
        );
      },
    );
  }

  Widget _buildMenuItem(IconData icon, String title, VoidCallback onTap, {Color? color}) {
    return ListTile(
      leading: Icon(icon, color: color ?? Colors.white),
      title: Text(title, style: TextStyle(color: color ?? Colors.white, fontSize: 15)),
      onTap: onTap,
    );
  }
}