import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminReportsScreen extends StatelessWidget {
  const AdminReportsScreen({super.key});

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
              ],
            ),
          );
        }
        
        return ListView.builder(
          itemCount: reports.length,
          itemBuilder: (context, index) {
            final doc = reports[index];
            final data = doc.data() as Map<String, dynamic>;
            
            return Card(
              margin: const EdgeInsets.all(8),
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
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            data['status'] ?? 'pending',
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                        const Spacer(),
                        Text(_formatDate(data['reportedAt']?.toDate())),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text('Slot: ${data['slotNumber'] ?? data['slotId']}', 
                         style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text('Campus: ${data['campus'] ?? 'N/A'}'),
                    const SizedBox(height: 8),
                    Text('Description: ${data['description'] ?? 'No description'}'),
                    const SizedBox(height: 8),
                    Text('Reported by: ${data['reportedBy'] ?? data['userEmail']}'),
                    if (data['status'] == 'pending') ...[
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: () async {
                          await doc.reference.update({'status': 'resolved'});
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Report resolved'), backgroundColor: Colors.green),
                          );
                        },
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                        child: const Text('Mark as Resolved'),
                      ),
                    ],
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
    return '${date.day}/${date.month} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}