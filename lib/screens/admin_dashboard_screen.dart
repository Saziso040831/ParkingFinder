import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'login_screen.dart';
import 'admin_qr_scanner_screen.dart';
import 'admin_manage_vip_screen.dart';
import '../models/campus.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  int _selectedIndex = 0;
  final user = FirebaseAuth.instance.currentUser;

  final List<Widget> _pages = [
    const AdminHomeScreen(),
    const AdminQRScannerScreen(),
    const AdminManageSlotsScreen(),
    const AdminReportsScreen(),
    const ActiveParkingsScreen(),
    const AdminManageVIPScreen(),
  ];

  final List<Map<String, dynamic>> _menuItems = [
    {'icon': Icons.dashboard, 'title': 'Dashboard', 'index': 0},
    {'icon': Icons.qr_code_scanner, 'title': 'Verify Booking', 'index': 1},
    {'icon': Icons.local_parking, 'title': 'Manage Slots', 'index': 2},
    {'icon': Icons.report, 'title': 'Reports', 'index': 3},
    {'icon': Icons.directions_car, 'title': 'Active Parkings', 'index': 4},
    {'icon': Icons.people, 'title': 'VIP Members', 'index': 5},
  ];

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_menuItems[_selectedIndex]['title']),
        backgroundColor: Colors.red.shade700,
        foregroundColor: Colors.white,
        actions: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'ADMIN',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            user?.email?.split('@')[0] ?? 'Admin',
            style: const TextStyle(fontSize: 14, color: Colors.white),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _logout,
            tooltip: 'Logout',
          ),
        ],
      ),
      body: _pages[_selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard), label: 'Dashboard'),
          NavigationDestination(icon: Icon(Icons.qr_code_scanner), label: 'Verify'),
          NavigationDestination(icon: Icon(Icons.local_parking), label: 'Slots'),
          NavigationDestination(icon: Icon(Icons.report), label: 'Reports'),
          NavigationDestination(icon: Icon(Icons.directions_car), label: 'Parkings'),
          NavigationDestination(icon: Icon(Icons.people), label: 'VIP'),
        ],
      ),
    );
  }
}

// ============ ADMIN HOME SCREEN ============

class AdminHomeScreen extends StatelessWidget {
  const AdminHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('reports')
          .where('status', isEqualTo: 'pending')
          .snapshots(),
      builder: (context, reportSnapshot) {
        final pendingReports = reportSnapshot.data?.docs.length ?? 0;

        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('parking_slots')
              .where('isClosed', isEqualTo: true)
              .snapshots(),
          builder: (context, slotSnapshot) {
            final closedSlots = slotSnapshot.data?.docs.length ?? 0;

            return StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('sessions')
                  .where('status', isEqualTo: 'active')
                  .snapshots(),
              builder: (context, sessionSnapshot) {
                final activeParkings = sessionSnapshot.data?.docs.length ?? 0;

                return SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const SizedBox(height: 20),
                      const Icon(
                        Icons.admin_panel_settings,
                        size: 80,
                        color: Colors.red,
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Admin Dashboard',
                        style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Welcome, Administrator',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                      const SizedBox(height: 30),

                      Row(
                        children: [
                          Expanded(
                            child: _buildStatCard(
                              'Pending Reports',
                              pendingReports.toString(),
                              Colors.orange,
                              Icons.report,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _buildStatCard(
                              'Closed Slots',
                              closedSlots.toString(),
                              Colors.red,
                              Icons.block,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _buildStatCard(
                              'Active Parkings',
                              activeParkings.toString(),
                              Colors.green,
                              Icons.directions_car,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _buildStatCard(
                              'Total Slots',
                              '250',
                              Colors.blue,
                              Icons.local_parking,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    Color color,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color, width: 1),
      ),
      child: Column(
        children: [
          Icon(icon, size: 32, color: color),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(title, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }
}

// ============ ADMIN MANAGE SLOTS SCREEN ============

class AdminManageSlotsScreen extends StatefulWidget {
  const AdminManageSlotsScreen({super.key});

  @override
  State<AdminManageSlotsScreen> createState() => _AdminManageSlotsScreenState();
}

class _AdminManageSlotsScreenState extends State<AdminManageSlotsScreen> {
  String _selectedCampus = 'Steve Biko Campus';
  final List<String> _campuses = Campus.getAllCampusNames();

  List<Map<String, dynamic>> _slots = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSlots();
  }

  Future<void> _loadSlots() async {
    setState(() => _isLoading = true);

    final snapshot = await FirebaseFirestore.instance
        .collection('parking_slots')
        .where('campus', isEqualTo: _selectedCampus)
        .get();

    setState(() {
      _slots = snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'slotNumber': data['slotNumber'] ?? 'N/A',
          'lotNumber': data['lotNumber'] ?? 'N/A',
          'isClosed': data['isClosed'] ?? false,
          'closedReason': data['closedReason'] ?? '',
          'status': data['status'] ?? '0',
        };
      }).toList();
      _isLoading = false;
    });
  }

  void _showManageSlotDialog(Map<String, dynamic> slot) {
    final isClosed = slot['isClosed'] == true;
    final reasonController = TextEditingController(
      text: slot['closedReason'] ?? '',
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Manage Slot ${slot['slotNumber']}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isClosed)
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.warning, color: Colors.red),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'This slot is currently closed',
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              decoration: InputDecoration(
                labelText: isClosed
                    ? 'Reason for closure'
                    : 'Reason to close slot',
                border: const OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final reason = reasonController.text.trim();
              if (reason.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please provide a reason'),
                    backgroundColor: Colors.red,
                  ),
                );
                return;
              }

              await FirebaseFirestore.instance
                  .collection('parking_slots')
                  .doc(slot['id'])
                  .update({
                    'isClosed': !isClosed,
                    'closedReason': reason,
                    'closedAt': FieldValue.serverTimestamp(),
                    'status': !isClosed ? '4' : '0',
                  });

              Navigator.pop(context);
              _loadSlots();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(isClosed ? 'Slot reopened' : 'Slot closed'),
                  backgroundColor: isClosed ? Colors.green : Colors.orange,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: isClosed ? Colors.green : Colors.red,
            ),
            child: Text(isClosed ? 'Reopen Slot' : 'Close Slot'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          color: Colors.grey.shade100,
          child: Row(
            children: [
              const Text(
                'Campus: ',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField(
                  initialValue: _selectedCampus,
                  items: _campuses.map((c) {
                    return DropdownMenuItem(value: c, child: Text(c));
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedCampus = value!;
                      _loadSlots();
                    });
                  },
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 5,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 1,
                  ),
                  itemCount: _slots.length,
                  itemBuilder: (context, index) {
                    final slot = _slots[index];
                    final isClosed = slot['isClosed'] == true;

                    return GestureDetector(
                      onTap: () => _showManageSlotDialog(slot),
                      child: Container(
                        decoration: BoxDecoration(
                          color: isClosed
                              ? Colors.red.shade100
                              : Colors.green.shade100,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isClosed ? Colors.red : Colors.green,
                            width: isClosed ? 2 : 1,
                          ),
                        ),
                        child: Stack(
                          children: [
                            Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    isClosed
                                        ? Icons.block
                                        : Icons.local_parking,
                                    color: isClosed ? Colors.red : Colors.green,
                                    size: 30,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    slot['slotNumber'],
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: isClosed
                                          ? Colors.red
                                          : Colors.black,
                                    ),
                                  ),
                                  Text(
                                    slot['lotNumber'],
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (isClosed)
                              const Positioned(
                                top: 4,
                                right: 4,
                                child: Icon(
                                  Icons.warning,
                                  size: 16,
                                  color: Colors.red,
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

// ============ ADMIN REPORTS SCREEN ============

// ============ ADMIN REPORTS SCREEN (FIXED) ============

class AdminReportsScreen extends StatelessWidget {
  const AdminReportsScreen({super.key});

  Future<void> _resolveReport(BuildContext context, String reportId) async {
    await FirebaseFirestore.instance.collection('reports').doc(reportId).update({
      'status': 'resolved',
      'resolvedAt': FieldValue.serverTimestamp(),
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Report marked as resolved'), backgroundColor: Colors.green),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('reports')
          .orderBy('reportedAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final reports = snapshot.data?.docs ?? [];

        if (reports.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.report, size: 64, color: Colors.grey),
                SizedBox(height: 16),
                Text('No reports yet', style: TextStyle(fontSize: 18)),
                SizedBox(height: 8),
                Text('Damage reports from field workers will appear here', style: TextStyle(color: Colors.grey)),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: reports.length,
          itemBuilder: (context, index) {
            final doc = reports[index];
            final data = doc.data() as Map<String, dynamic>;

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: data['status'] == 'pending' ? Colors.orange : Colors.green,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            data['status'] ?? 'pending',
                            style: const TextStyle(color: Colors.white, fontSize: 10),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          _formatDate(data['reportedAt']?.toDate()),
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Slot: ${data['slotNumber'] ?? data['slotId']}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    const SizedBox(height: 4),
                    Text('Campus: ${data['campus'] ?? 'N/A'}'),
                    Text('Type: ${data['damageType'] ?? data['issueType'] ?? 'Damage Report'}'),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(8)),
                      child: Text(data['description'] ?? 'No description', style: const TextStyle(fontSize: 12)),
                    ),
                    const SizedBox(height: 8),
                    Text('Reported by: ${data['reportedBy'] ?? data['userEmail']}', style: const TextStyle(fontSize: 12)),
                    if (data['status'] == 'pending')
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () => _resolveReport(context, doc.id),
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                            child: const Text('Mark as Resolved'),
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

  String _formatDate(DateTime? date) {
    if (date == null) return 'N/A';
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}

  String _formatDate(DateTime? date) {
    if (date == null) return 'N/A';
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }


// ============ ACTIVE PARKINGS SCREEN ============

class ActiveParkingsScreen extends StatelessWidget {
  const ActiveParkingsScreen({super.key});

  Future<void> _sendAnnouncement(
    BuildContext context,
    String userEmail,
    String message,
    String slotNumber,
    String userName,
  ) async {
    if (message.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a message'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 16),
            Text('Sending announcement...'),
          ],
        ),
      ),
    );

    try {
      await FirebaseFirestore.instance.collection('announcements').add({
        'title': '🚗 Parking Alert for $userName',
        'message': message,
        'slotNumber': slotNumber,
        'userEmail': userEmail,
        'timestamp': FieldValue.serverTimestamp(),
        'sentBy': 'Admin',
        'type': 'parking_alert',
      });

      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Alert sent to announcements!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to send alert: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showSendAlertDialog(
    BuildContext context,
    Map<String, dynamic> session,
  ) {
    final messageController = TextEditingController();
    final userEmail = session['userEmail'];
    final slotNumber = session['slotNumber'];
    final userName = session['userName'];

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Send Alert'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Driver: $userName',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            Text('Email: $userEmail'),
            Text('Slot: $slotNumber'),
            const SizedBox(height: 16),
            const Text(
              'Message:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: messageController,
              decoration: const InputDecoration(
                hintText: 'Enter alert message...',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final message = messageController.text.trim();
              if (message.isNotEmpty) {
                Navigator.pop(context);
                await _sendAnnouncement(
                  context,
                  userEmail,
                  message,
                  slotNumber,
                  userName,
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please enter a message'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            child: const Text('Send Alert'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('sessions')
          .where('status', isEqualTo: 'active')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        final sessions = snapshot.data?.docs ?? [];

        if (sessions.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.local_parking, size: 64, color: Colors.grey),
                SizedBox(height: 16),
                Text('No active parkings', style: TextStyle(fontSize: 18)),
                SizedBox(height: 8),
                Text(
                  'Users who have entered the gate will appear here',
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: sessions.length,
          itemBuilder: (context, index) {
            final doc = sessions[index];
            final data = doc.data() as Map<String, dynamic>;

            final startTime = data['startTime']?.toDate();
            String duration = 'N/A';
            String timeWarning = '';
            if (startTime != null) {
              final diff = DateTime.now().difference(startTime);
              duration = '${diff.inHours}h ${diff.inMinutes % 60}m';
              if (diff.inHours >= 8) {
                timeWarning = '⚠️ Time running out!';
              }
            }

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(
                            color: Colors.green,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'ACTIVE',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        ),
                        const Spacer(),
                        if (timeWarning.isNotEmpty)
                          Text(
                            timeWarning,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.red,
                            ),
                          ),
                        const SizedBox(width: 8),
                        Text(
                          'Duration: $duration',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Icon(Icons.person, size: 20, color: Colors.blue),
                        const SizedBox(width: 8),
                        Text(
                          '${data['userName'] ?? ''} ${data['userSurname'] ?? ''}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.email, size: 16, color: Colors.grey),
                        const SizedBox(width: 8),
                        Text(data['userEmail'] ?? 'No email'),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(
                          Icons.local_parking,
                          size: 16,
                          color: Colors.grey,
                        ),
                        const SizedBox(width: 8),
                        Text('Slot: ${data['slotNumber']}'),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: () => _showSendAlertDialog(context, data),
                      icon: const Icon(Icons.notifications_active),
                      label: const Text('Send Alert'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 40),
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
}