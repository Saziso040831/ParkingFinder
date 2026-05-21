import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AnnouncementsScreen extends StatelessWidget {
  const AnnouncementsScreen({super.key});

  String _formatTime(DateTime? time) {
    if (time == null) return 'Just now';
    final now = DateTime.now();
    final diff = now.difference(time);
    if (diff.inDays > 0) return '${diff.inDays} days ago';
    if (diff.inHours > 0) return '${diff.inHours} hours ago';
    if (diff.inMinutes > 0) return '${diff.inMinutes} minutes ago';
    return 'Just now';
  }

  IconData _getIconForType(String type) {
    switch (type) {
      case 'time_alert': return Icons.timer;
      case 'start_alert': return Icons.play_arrow;
      case 'parking_alert': return Icons.warning;
      case 'penalty': return Icons.money_off;
      default: return Icons.announcement;
    }
  }

  Color _getColorForType(String type) {
    switch (type) {
      case 'time_alert': return Colors.orange;
      case 'start_alert': return Colors.green;
      case 'parking_alert': return Colors.red;
      case 'penalty': return Colors.purple;
      default: return Colors.blue;
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final userEmail = user?.email ?? '';
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Announcements & Alerts'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('announcements')
            .orderBy('timestamp', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          
          // Filter announcements for current user (personal alerts) or general announcements
          var announcements = snapshot.data?.docs ?? [];
          announcements = announcements.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            final userEmailFilter = data['userEmail'] as String?;
            // Show if it's for this user OR it's a general announcement (no userEmail)
            return userEmailFilter == null || userEmailFilter == userEmail || userEmailFilter.isEmpty;
          }).toList();
          
          if (announcements.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.announcement, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('No announcements', style: TextStyle(fontSize: 18)),
                  SizedBox(height: 8),
                  Text('You will receive alerts here', style: TextStyle(color: Colors.grey)),
                ],
              ),
            );
          }
          
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: announcements.length,
            itemBuilder: (context, index) {
              final doc = announcements[index];
              final data = doc.data() as Map<String, dynamic>;
              final type = data['type'] ?? 'announcement';
              
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: _getColorForType(type).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(_getIconForType(type), color: _getColorForType(type), size: 24),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              data['title'] ?? 'Announcement',
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            Text(data['message'] ?? ''),
                            if (data['slotNumber'] != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  '📍 Slot: ${data['slotNumber']}',
                                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                                ),
                              ),
                            const SizedBox(height: 8),
                            Text(
                              _formatTime(data['timestamp']?.toDate()),
                              style: TextStyle(fontSize: 10, color: Colors.grey[500]),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}