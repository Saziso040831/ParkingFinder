import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/campus.dart';

class FieldWorkerReportScreen extends StatefulWidget {
  const FieldWorkerReportScreen({super.key});

  @override
  State<FieldWorkerReportScreen> createState() => _FieldWorkerReportScreenState();
}

class _FieldWorkerReportScreenState extends State<FieldWorkerReportScreen> {
  String selectedCampus = 'Steve Biko Campus';
  String? selectedSlotId;
  String? selectedSlotNumber;
  final TextEditingController descriptionController = TextEditingController();
  bool isSubmitting = false;
  
  final List<String> campuses = Campus.getAllCampusNames();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Report Damaged Slot'),
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => setState(() {}),
          ),
        ],
      ),
      body: Column(
        children: [
          // Campus Selector
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.grey.shade100,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Select Campus:', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                DropdownButtonFormField(
                  initialValue: selectedCampus,
                  items: campuses.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                  onChanged: (value) {
                    setState(() {
                      selectedCampus = value!;
                      selectedSlotId = null;
                      selectedSlotNumber = null;
                    });
                  },
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          
          // Slots Grid - Shows ALL 50 slots
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('parking_slots')
                  .where('campus', isEqualTo: selectedCampus)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }
                
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.error, size: 48, color: Colors.grey),
                        SizedBox(height: 16),
                        Text('No slots found for this campus'),
                      ],
                    ),
                  );
                }
                
                final slots = snapshot.data!.docs;
                
                return GridView.builder(
                  padding: const EdgeInsets.all(12),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 5,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 1,
                  ),
                  itemCount: slots.length,
                  itemBuilder: (context, index) {
                    final doc = slots[index];
                    final data = doc.data() as Map<String, dynamic>;
                    final slotNumber = data['slotNumber'] ?? 'N/A';
                    final isClosed = data['isClosed'] == true;
                    final isSelected = selectedSlotId == doc.id;
                    
                    Color bgColor;
                    if (isClosed) {
                      bgColor = Colors.red;
                    } else if (isSelected) {
                      bgColor = Colors.blue;
                    } else {
                      bgColor = Colors.green;
                    }
                    
                    return GestureDetector(
                      onTap: () {
                        if (!isClosed) {
                          setState(() {
                            selectedSlotId = doc.id;
                            selectedSlotNumber = slotNumber;
                          });
                        }
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: bgColor,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                isClosed ? Icons.block : Icons.local_parking,
                                color: Colors.white,
                                size: 24,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                slotNumber,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              if (isClosed)
                                const Icon(Icons.warning, color: Colors.white, size: 14),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          
          // Report Form
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [BoxShadow(color: Colors.grey.shade300, blurRadius: 4)],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: selectedSlotId != null ? Colors.green.shade100 : Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    selectedSlotId != null 
                        ? '✅ Selected Slot: $selectedSlotNumber' 
                        : '⚠️ Tap on a GREEN slot to select it',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: selectedSlotId != null ? Colors.green : Colors.grey,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descriptionController,
                  decoration: const InputDecoration(
                    labelText: 'Damage Description',
                    hintText: 'e.g., Cracked surface, broken sign, faded markings...',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: (selectedSlotId == null || descriptionController.text.isEmpty || isSubmitting)
                      ? null
                      : () async {
                          setState(() => isSubmitting = true);
                          
                          try {
                            final user = FirebaseAuth.instance.currentUser;
                            
                            await FirebaseFirestore.instance.collection('reports').add({
                              'campus': selectedCampus,
                              'slotId': selectedSlotId,
                              'slotNumber': selectedSlotNumber,
                              'description': descriptionController.text,
                              'reportedBy': user?.email ?? 'fieldworker',
                              'reportedAt': FieldValue.serverTimestamp(),
                              'status': 'pending',
                              'type': 'damage',
                            });
                            
                            await FirebaseFirestore.instance
                                .collection('parking_slots')
                                .doc(selectedSlotId)
                                .update({
                              'isClosed': true,
                              'closedReason': descriptionController.text,
                              'status': '4',
                            });
                            
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('✅ Report submitted! Slot has been closed.'),
                                backgroundColor: Colors.green,
                              ),
                            );
                            
                            setState(() {
                              selectedSlotId = null;
                              selectedSlotNumber = null;
                              descriptionController.clear();
                              isSubmitting = false;
                            });
                          } catch (e) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('❌ Error: $e'), backgroundColor: Colors.red),
                            );
                            setState(() => isSubmitting = false);
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: isSubmitting 
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Submit Report', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}