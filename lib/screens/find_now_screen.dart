import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/campus.dart';
import 'time_selection_screen.dart';

class FindNowScreen extends StatefulWidget {
  const FindNowScreen({super.key});

  @override
  State<FindNowScreen> createState() => _FindNowScreenState();
}

class _FindNowScreenState extends State<FindNowScreen> {
  String _selectedCampus = 'Steve Biko Campus';
  final List<String> _campuses = [
    'Steve Biko Campus',
    'ML Sultan Campus',
    'Ritson Campus',
  ];
  List<Map<String, dynamic>> _availableSlots = [];
  bool _isLoading = false;
  final TextEditingController _destinationController = TextEditingController();

  Future<void> _findNow() async {
    if (_destinationController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter your destination'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final slots = await FirebaseFirestore.instance
          .collection('parking_slots')
          .where('campus', isEqualTo: _selectedCampus)
          .where('status', isEqualTo: '0')
          .get();

      setState(() {
        _availableSlots = slots.docs.map((doc) {
          final data = doc.data();
          return {
            'id': doc.id,
            'slotNumber': data['slotNumber'] ?? 'N/A',
            'lotNumber': data['lotNumber'] ?? 'N/A',
            'isClosed': data['isClosed'] == true,
          };
        }).toList();
        _isLoading = false;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
      setState(() => _isLoading = false);
    }
  }

  void _bookSlot(Map<String, dynamic> slot) {
    final slotMap = {
      'slotNumber': slot['slotNumber'],
      'lotNumber': slot['lotNumber'],
      'id': slot['id'],
    };

    final campus = Campus.getAllCampuses().firstWhere(
      (c) => c.displayName == _selectedCampus,
      orElse: () => Campus.getAllCampuses()[0],
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            TimeSelectionScreen(campus: campus, selectedSlot: slotMap),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Find a Spot'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    DropdownButtonFormField(
                      initialValue: _selectedCampus,
                      items: _campuses.map((c) {
                        return DropdownMenuItem(value: c, child: Text(c));
                      }).toList(),
                      onChanged: (value) =>
                          setState(() => _selectedCampus = value!),
                      decoration: const InputDecoration(
                        labelText: 'Select Campus',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _destinationController,
                      decoration: const InputDecoration(
                        labelText: 'Enter your destination',
                        hintText: 'e.g., Library, Admin Building',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _findNow,
                        icon: const Icon(Icons.search),
                        label: const Text('Find Available Spots'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            if (_isLoading)
              const Center(child: CircularProgressIndicator())
            else if (_availableSlots.isNotEmpty)
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Available Parking Slots',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: ListView.builder(
                        itemCount: _availableSlots.length,
                        itemBuilder: (context, index) {
                          final slot = _availableSlots[index];
                          final isClosed = slot['isClosed'] == true;

                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: Icon(
                                Icons.local_parking,
                                color: isClosed ? Colors.red : Colors.green,
                              ),
                              title: Text('Slot ${slot['slotNumber']}'),
                              subtitle: Text('Lot ${slot['lotNumber']}'),
                              trailing: isClosed
                                  ? const Chip(
                                      label: Text('Closed'),
                                      backgroundColor: Colors.red,
                                      labelStyle: TextStyle(
                                        color: Colors.white,
                                      ),
                                    )
                                  : ElevatedButton(
                                      onPressed: () => _bookSlot(slot),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.green,
                                      ),
                                      child: const Text('Book'),
                                    ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              )
            else if (!_isLoading && _destinationController.text.isNotEmpty)
              const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.local_parking, size: 64, color: Colors.grey),
                    SizedBox(height: 16),
                    Text(
                      'No available slots found',
                      style: TextStyle(fontSize: 16),
                    ),
                    Text(
                      'Try a different campus',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
