import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/campus.dart';
import 'campus_selection_screen.dart';
import 'parking_slots_screen.dart';
import 'my_bookings_screen.dart';
import 'find_my_car_screen.dart';
import 'report_issue_screen.dart';
import 'announcements_screen.dart';
import 'find_now_screen.dart';
import 'profile_screen.dart';
import 'login_screen.dart';

class UserDashboardScreen extends StatefulWidget {
  const UserDashboardScreen({super.key});

  @override
  State<UserDashboardScreen> createState() => _UserDashboardScreenState();
}

class _UserDashboardScreenState extends State<UserDashboardScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  String _userName = 'User';
  String _userEmail = '';

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        setState(() {
          _userName = data['name'] ?? 'User';
          _userEmail = user.email ?? '';
        });
      }
    }
  }

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
      );
    }
  }

  void _showCampusSelectionForBooking() {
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
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => ParkingSlotsScreen(campus: campus)),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.school, color: Colors.purple),
              title: const Text('ML Sultan Campus'),
              onTap: () {
                Navigator.pop(context);
                final campus = Campus.getAllCampuses().firstWhere((c) => c.displayName == 'ML Sultan Campus');
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => ParkingSlotsScreen(campus: campus)),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.location_city, color: Colors.teal),
              title: const Text('Ritson Campus'),
              onTap: () {
                Navigator.pop(context);
                final campus = Campus.getAllCampuses().firstWhere((c) => c.displayName == 'Ritson Campus');
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => ParkingSlotsScreen(campus: campus)),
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
    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(
        title: const Text('ParkEase'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.menu),
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Center(child: Text(_userName)),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _logout,
          ),
        ],
      ),
      drawer: Drawer(
        child: Container(
          color: Colors.blue.shade900,
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              DrawerHeader(
                decoration: BoxDecoration(color: Colors.blue.shade800),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: Colors.white,
                      child: Text(
                        _userName.isNotEmpty ? _userName[0].toUpperCase() : 'U',
                        style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: Colors.blue),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(_userName, style: const TextStyle(color: Colors.white, fontSize: 18)),
                    Text(_userEmail, style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  ],
                ),
              ),
              _buildDrawerItem(Icons.dashboard, 'Dashboard', () => Navigator.pop(context)),
              _buildDrawerItem(Icons.map, 'View on Map', () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (context) => const CampusSelectionScreen()));
              }),
              _buildDrawerItem(Icons.local_parking, 'Book a Slot', () {
                Navigator.pop(context);
                _showCampusSelectionForBooking();
              }),
              _buildDrawerItem(Icons.book_online, 'My Bookings', () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (context) => const MyBookingsScreen()));
              }),
              _buildDrawerItem(Icons.directions_car, 'Find My Car', () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (context) => const FindMyCarScreen()));
              }),
              _buildDrawerItem(Icons.report, 'Report Issue', () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (context) => const ReportIssueScreen()));
              }),
              _buildDrawerItem(Icons.announcement, 'Announcements', () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (context) => const AnnouncementsScreen()));
              }),
              _buildDrawerItem(Icons.person, 'Profile', () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (context) => const ProfileScreen()));
              }),
              const Divider(color: Colors.white24),
              _buildDrawerItem(Icons.logout, 'Logout', _logout, color: Colors.red),
            ],
          ),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1A237E), Color(0xFF0D47A1), Color(0xFF42A5F5)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 30),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.local_parking, size: 60, color: Colors.white),
              ),
              const SizedBox(height: 20),
              const Text(
                'Welcome to ParkEase',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white),
              ),
              const SizedBox(height: 10),
              Text(
                'Select an option below',
                style: TextStyle(fontSize: 16, color: Colors.white.withOpacity(0.8)),
              ),
              const SizedBox(height: 40),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _buildButton(
                            icon: Icons.map,
                            title: 'VIEW ON MAP',
                            subtitle: 'See parking slots',
                            color: Colors.blue,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => const CampusSelectionScreen()),
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildButton(
                            icon: Icons.local_parking,
                            title: 'BOOK A SLOT',
                            subtitle: 'Reserve a spot',
                            color: Colors.green,
                            onTap: _showCampusSelectionForBooking,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _buildButton(
                            icon: Icons.book_online,
                            title: 'MY BOOKINGS',
                            subtitle: 'View bookings',
                            color: Colors.orange,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => const MyBookingsScreen()),
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildButton(
                            icon: Icons.directions_car,
                            title: 'FIND MY CAR',
                            subtitle: 'Locate vehicle',
                            color: Colors.purple,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => const FindMyCarScreen()),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _buildButton(
                            icon: Icons.report,
                            title: 'REPORT ISSUE',
                            subtitle: 'Report problem',
                            color: Colors.red,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => const ReportIssueScreen()),
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildButton(
                            icon: Icons.announcement,
                            title: 'ANNOUNCEMENTS',
                            subtitle: 'Campus news',
                            color: Colors.teal,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => const AnnouncementsScreen()),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _buildButton(
                            icon: Icons.person,
                            title: 'MY PROFILE',
                            subtitle: 'View profile',
                            color: Colors.indigo,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => const ProfileScreen()),
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildButton(
                            icon: Icons.search,
                            title: 'FIND A SPOT',
                            subtitle: 'AI recommends',
                            color: Colors.cyan,
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => const FindNowScreen()),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildButton({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, size: 40, color: color),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: color),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(fontSize: 10, color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawerItem(IconData icon, String title, VoidCallback onTap, {Color? color}) {
    return ListTile(
      leading: Icon(icon, color: color ?? Colors.white),
      title: Text(title, style: TextStyle(color: color ?? Colors.white)),
      onTap: onTap,
    );
  }
}