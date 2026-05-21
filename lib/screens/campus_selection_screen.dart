import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/campus.dart';
import 'open_street_map_screen.dart';
import 'parking_slots_screen.dart';

class CampusSelectionScreen extends StatefulWidget {
  const CampusSelectionScreen({super.key});

  @override
  State<CampusSelectionScreen> createState() => _CampusSelectionScreenState();
}

class _CampusSelectionScreenState extends State<CampusSelectionScreen> {
  String _userName = 'User';
  Campus? _selectedCampus;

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
        });
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    final campuses = Campus.getAllCampuses();
    
    return Container(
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
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.local_parking, size: 50, color: Colors.white),
            ),
            const SizedBox(height: 16),
            const Text(
              'Select Your Campus',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            const SizedBox(height: 8),
            Text(
              'Choose a campus to view or book parking',
              style: TextStyle(fontSize: 16, color: Colors.white.withOpacity(0.8)),
            ),
            
            // Two Action Buttons - Visible immediately
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        if (_selectedCampus == null) {
                          _showError('Please select a campus first');
                          return;
                        }
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => OpenStreetMapScreen(campus: _selectedCampus!),
                          ),
                        );
                      },
                      icon: const Icon(Icons.map),
                      label: const Text(
                        'View on Map',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        if (_selectedCampus == null) {
                          _showError('Please select a campus first');
                          return;
                        }
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ParkingSlotsScreen(campus: _selectedCampus!),
                          ),
                        );
                      },
                      icon: const Icon(Icons.local_parking),
                      label: const Text(
                        'Check Available Slots',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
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
            
            const SizedBox(height: 20),
            
            // Campus Grid
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 1.1,
                  ),
                  itemCount: campuses.length,
                  itemBuilder: (context, index) {
                    final campus = campuses[index];
                    final isSelected = _selectedCampus?.name == campus.name;
                    
                    IconData campusIcon;
                    Color cardColor;
                    
                    switch (campus.name) {
                      case CampusName.steveBiko:
                        campusIcon = Icons.business_center;
                        cardColor = Colors.blue;
                        break;
                      case CampusName.mlSultan:
                        campusIcon = Icons.school;
                        cardColor = Colors.purple;
                        break;
                      case CampusName.ritson:
                        campusIcon = Icons.location_city;
                        cardColor = Colors.teal;
                        break;
                      case CampusName.city:
                        campusIcon = Icons.location_city;
                        cardColor = Colors.orange;
                        break;
                      case CampusName.brickfield:
                        campusIcon = Icons.factory;
                        cardColor = Colors.brown;
                        break;
                    }
                    
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedCampus = campus;
                        });
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: isSelected 
                                ? [cardColor, cardColor.withOpacity(0.8)]
                                : [Colors.white, Colors.grey.shade50],
                          ),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isSelected ? cardColor : Colors.grey.shade300,
                            width: isSelected ? 3 : 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              campusIcon,
                              size: 40,
                              color: isSelected ? Colors.white : cardColor,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              campus.displayName,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                color: isSelected ? Colors.white : Colors.black87,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            if (isSelected)
                              const Padding(
                                padding: EdgeInsets.only(top: 8),
                                child: Icon(Icons.check_circle, size: 20, color: Colors.white),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}