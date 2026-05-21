import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminManageSlotsScreen extends StatelessWidget {
  const AdminManageSlotsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('parking_slots').snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
              
              final slots = snapshot.data!.docs;
              
              return GridView.builder(
                padding: const EdgeInsets.all(12),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 5,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                ),
                itemCount: slots.length,
                itemBuilder: (context, index) {
                  final doc = slots[index];
                  final data = doc.data() as Map<String, dynamic>;
                  final isClosed = data['isClosed'] == true;
                  
                  return GestureDetector(
                    onTap: () => _showManageDialog(context, doc.id, data['slotNumber'], isClosed),
                    child: Container(
                      decoration: BoxDecoration(
                        color: isClosed ? Colors.red : Colors.green,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Center(
                        child: Text(
                          data['slotNumber'] ?? 'N/A',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  void _showManageDialog(BuildContext context, String slotId, String slotNumber, bool isClosed) {
    final reasonController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${isClosed ? 'Reopen' : 'Close'} Slot $slotNumber'),
        content: TextField(
          controller: reasonController,
          decoration: InputDecoration(
            hintText: isClosed ? 'Reason for reopening' : 'Reason for closing',
            border: const OutlineInputBorder(),
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (reasonController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please provide a reason'), backgroundColor: Colors.red),
                );
                return;
              }
              
              await FirebaseFirestore.instance.collection('parking_slots').doc(slotId).update({
                'isClosed': !isClosed,
                'closedReason': reasonController.text,
                'status': !isClosed ? '4' : '0',
              });
              
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(isClosed ? 'Slot reopened' : 'Slot closed'), backgroundColor: Colors.orange),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: isClosed ? Colors.green : Colors.red),
            child: Text(isClosed ? 'Reopen' : 'Close'),
          ),
        ],
      ),
    );
  }
}