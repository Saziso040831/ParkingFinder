import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

class FindMyCarScreen extends StatefulWidget {
  const FindMyCarScreen({super.key});

  @override
  State<FindMyCarScreen> createState() => _FindMyCarScreenState();
}

class _FindMyCarScreenState extends State<FindMyCarScreen> {
  Map<String, dynamic>? _activeSession;
  bool _isLoading = true;
  bool _hasActiveSession = false;
  LatLng? _currentLocation;

  @override
  void initState() {
    super.initState();
    _checkActiveSession();
    _getCurrentLocation();
  }

  Future<void> _getCurrentLocation() async {
    var status = await Permission.location.status;
    if (!status.isGranted) {
      status = await Permission.location.request();
    }

    if (status.isGranted) {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (serviceEnabled) {
        final position = await Geolocator.getCurrentPosition();
        setState(() {
          _currentLocation = LatLng(position.latitude, position.longitude);
        });
      }
    }
  }

  Future<void> _checkActiveSession() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() {
        _isLoading = false;
        _hasActiveSession = false;
      });
      return;
    }

    // First check if user has an active session (parked)
    final sessionQuery = await FirebaseFirestore.instance
        .collection('sessions')
        .where('userId', isEqualTo: user.uid)
        .where('status', isEqualTo: 'active')
        .limit(1)
        .get();

    if (sessionQuery.docs.isNotEmpty) {
      final sessionData = sessionQuery.docs.first.data();
      final slotId = sessionData['slotId'];
      
      // Get slot details from parking_slots
      final slotDoc = await FirebaseFirestore.instance
          .collection('parking_slots')
          .doc(slotId)
          .get();
      
      if (slotDoc.exists) {
        final slotData = slotDoc.data() as Map<String, dynamic>;
        
        // Get booking details for time info
        final bookingDoc = await FirebaseFirestore.instance
            .collection('bookings')
            .doc(sessionData['bookingId'])
            .get();
        
        final bookingData = bookingDoc.data();
        
        setState(() {
          _activeSession = {
            'sessionId': sessionQuery.docs.first.id,
            'slotId': slotId,
            'startTime': sessionData['startTime'],
            'latitude': slotData['latitude'] is String 
                ? double.parse(slotData['latitude']) 
                : slotData['latitude'],
            'longitude': slotData['longitude'] is String 
                ? double.parse(slotData['longitude']) 
                : slotData['longitude'],
            'campus': slotData['campus'],
            'lotNumber': slotData['lotNumber'],
            'slotNumber': slotData['slotNumber'],
            'endTime': bookingData?['endTime']?.toDate(),
            'vehiclePlate': sessionData['vehiclePlate'] ?? bookingData?['vehiclePlate'] ?? 'N/A',
          };
          _hasActiveSession = true;
          _isLoading = false;
        });
        return;
      }
    }
    
    setState(() {
      _hasActiveSession = false;
      _isLoading = false;
    });
  }

  void _navigateToCar() {
    if (_activeSession == null) return;
    
    final lat = _activeSession!['latitude'];
    final lng = _activeSession!['longitude'];
    
    if (lat == null || lng == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Slot location not available'), backgroundColor: Colors.red),
      );
      return;
    }
    
    String url;
    if (_currentLocation != null) {
      url = 'https://www.google.com/maps/dir/${_currentLocation!.latitude},${_currentLocation!.longitude}/$lat,$lng';
    } else {
      url = 'https://www.google.com/maps/search/?api=1&query=$lat,$lng';
    }
    
    launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Find My Car'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
              Navigator.pushReplacementNamed(context, '/user');
            }
          },
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _hasActiveSession && _activeSession != null
              ? SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const Icon(Icons.directions_car, size: 80, color: Colors.green),
                      const SizedBox(height: 16),
                      const Text(
                        'Your Car is Parked Here',
                        style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 24),
                      Card(
                        elevation: 4,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              _buildInfoRow('Campus', _activeSession!['campus'] ?? 'N/A', Icons.business),
                              const Divider(),
                              _buildInfoRow('Parking Lot', _activeSession!['lotNumber'] ?? 'N/A', Icons.local_parking),
                              const Divider(),
                              _buildInfoRow('Slot Number', _activeSession!['slotNumber'] ?? 'N/A', Icons.pin_drop),
                              const Divider(),
                              _buildInfoRow('Vehicle Plate', _activeSession!['vehiclePlate'] ?? 'N/A', Icons.directions_car),
                              const Divider(),
                              _buildInfoRow('Parked Since', _formatTime(_activeSession!['startTime']?.toDate()), Icons.access_time),
                              if (_activeSession!['endTime'] != null) ...[
                                const Divider(),
                                _buildInfoRow('Until', _formatTime(_activeSession!['endTime']), Icons.timer),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _navigateToCar,
                          icon: const Icon(Icons.directions),
                          label: const Text('Navigate to My Car'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () {
                            if (Navigator.canPop(context)) {
                              Navigator.pop(context);
                            } else {
                              Navigator.pushReplacementNamed(context, '/user');
                            }
                          },
                          icon: const Icon(Icons.arrow_back),
                          label: const Text('Go Back'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.blue,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            side: const BorderSide(color: Colors.blue),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.directions_car, size: 80, color: Colors.grey),
                      const SizedBox(height: 16),
                      const Text(
                        'No Active Parking Session',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'You don\'t have an active parking session',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton.icon(
                        onPressed: () {
                          if (Navigator.canPop(context)) {
                            Navigator.pop(context);
                          } else {
                            Navigator.pushReplacementNamed(context, '/user');
                          }
                        },
                        icon: const Icon(Icons.arrow_back),
                        label: const Text('Go Back'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }

  Widget _buildInfoRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.blue),
          const SizedBox(width: 12),
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          const Text(':'),
          const SizedBox(width: 12),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  String _formatTime(DateTime? time) {
    if (time == null) return 'N/A';
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }
}

// Helper class for location coordinates
class LatLng {
  final double latitude;
  final double longitude;
  LatLng(this.latitude, this.longitude);
}