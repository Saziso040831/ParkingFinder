import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/campus.dart';
import '../widgets/user_sidebar.dart';
import 'time_selection_screen.dart';

class OpenStreetMapScreen extends StatefulWidget {
  final Campus campus;
  const OpenStreetMapScreen({super.key, required this.campus});

  @override
  State<OpenStreetMapScreen> createState() => _OpenStreetMapScreenState();
}

class _OpenStreetMapScreenState extends State<OpenStreetMapScreen> {
  final MapController _mapController = MapController();
  LatLng? _currentLocation;
  bool _isLoadingLocation = true;
  List<Map<String, dynamic>> _slots = [];
  bool _isLoading = true;

  final Map<String, LatLng> _campusLocations = {
    'Steve Biko Campus': const LatLng(-29.853194, 31.005028),
    'ML Sultan Campus': const LatLng(-29.849972, 31.009472),
    'Ritson Campus': const LatLng(-29.852389, 31.007417),
    'City Campus': const LatLng(-29.861389, 31.010444),
    'Brickfield Campus': const LatLng(-29.844139, 30.988167),
  };

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
    _loadSlots();
  }

  Future<void> _loadSlots() async {
    setState(() => _isLoading = true);
    
    final snapshot = await FirebaseFirestore.instance
        .collection('parking_slots')
        .where('campus', isEqualTo: widget.campus.displayName)
        .get();
    
    setState(() {
      _slots = snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'slotNumber': data['slotNumber'] ?? 'N/A',
          'lotNumber': data['lotNumber'] ?? 'N/A',
          'isClosed': data['isClosed'] == true,
          'closedReason': data['closedReason'] ?? '',
          'status': data['status'] ?? '0',
          'latitude': data['latitude'] != null ? double.parse(data['latitude'].toString()) : 0.0,
          'longitude': data['longitude'] != null ? double.parse(data['longitude'].toString()) : 0.0,
        };
      }).toList();
      _isLoading = false;
    });
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _isLoadingLocation = true);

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
          _isLoadingLocation = false;
        });
      } else {
        setState(() => _isLoadingLocation = false);
      }
    } else {
      setState(() => _isLoadingLocation = false);
    }
  }

  Color _getSlotColor(String status, bool isClosed) {
    if (isClosed) return Colors.red;
    if (status == '1') return Colors.red;      // Taken
    if (status == '2') return Colors.blue;     // Reserved/Booked
    return Colors.green;                        // Available
  }

  String _getSlotStatusText(String status, bool isClosed) {
    if (isClosed) return 'CLOSED';
    if (status == '1') return 'TAKEN';
    if (status == '2') return 'BOOKED';
    return 'AVAILABLE';
  }

  void _showSlotDetails(Map<String, dynamic> slot) {
    final isClosed = slot['isClosed'] == true;
    final status = slot['status'] ?? '0';
    final statusText = _getSlotStatusText(status, isClosed);
    
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: _getSlotColor(status, isClosed),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Slot ${slot['slotNumber']}',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildDetailRow('Campus', widget.campus.displayName),
            _buildDetailRow('Parking Lot', slot['lotNumber']),
            _buildDetailRow('Status', statusText),
            if (isClosed) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning, color: Colors.red, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Closed: ${slot['closedReason']}',
                        style: const TextStyle(fontSize: 12, color: Colors.red),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            if (status == '0' && !isClosed)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => TimeSelectionScreen(
                          campus: widget.campus,
                          selectedSlot: slot,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.book),
                  label: const Text('Book This Slot'),
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(width: 80, child: Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey))),
          const Text(':'),
          const SizedBox(width: 8),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 12))),
        ],
      ),
    );
  }

  List<Marker> _buildMarkers() {
    final markers = <Marker>[];
    final campusLocation = _campusLocations[widget.campus.displayName]!;
    
    for (var slot in _slots) {
      final isClosed = slot['isClosed'] == true;
      final status = slot['status'] ?? '0';
      final slotColor = _getSlotColor(status, isClosed);
      
      LatLng position;
      if (slot['latitude'] != 0.0 && slot['longitude'] != 0.0) {
        position = LatLng(slot['latitude'], slot['longitude']);
      } else {
        final slotIndex = int.tryParse(slot['slotNumber'].replaceAll('P', '')) ?? 1;
        final angle = (slotIndex * 18) * (3.14159 / 180);
        final radius = 60.0;
        final latOffset = (radius * 0.000009) * (slotIndex % 2 == 0 ? 1 : -1);
        final lngOffset = (radius * 0.000011) * (slotIndex % 3 == 0 ? 1 : -1);
        position = LatLng(
          campusLocation.latitude + latOffset,
          campusLocation.longitude + lngOffset,
        );
      }
      
      markers.add(
        Marker(
          width: 50,
          height: 50,
          point: position,
          child: GestureDetector(
            onTap: () => _showSlotDetails(slot),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: slotColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.3),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                  child: Icon(
                    isClosed ? Icons.block : Icons.local_parking,
                    size: 18,
                    color: Colors.white,
                  ),
                ),
                Container(
                  margin: const EdgeInsets.only(top: 2),
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.7),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    slot['slotNumber'],
                    style: const TextStyle(color: Colors.white, fontSize: 8),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return markers;
  }

  @override
  Widget build(BuildContext context) {
    final campusLocation = _campusLocations[widget.campus.displayName]!;
    final availableCount = _slots.where((s) => !s['isClosed'] && s['status'] == '0').length;
    final takenCount = _slots.where((s) => s['status'] == '1').length;
    final bookedCount = _slots.where((s) => s['status'] == '2').length;

    return UserSidebar(
      child: Scaffold(
        appBar: AppBar(
          title: Text('${widget.campus.displayName} - Map'),
          backgroundColor: Colors.blue,
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              icon: const Icon(Icons.my_location),
              onPressed: _getCurrentLocation,
              tooltip: 'My Location',
            ),
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _loadSlots,
            ),
          ],
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Stack(
                children: [
                  FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: campusLocation,
                      initialZoom: 16.0,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.example.parking_finder',
                      ),
                      CircleLayer(
                        circles: [
                          CircleMarker(
                            point: campusLocation,
                            radius: 150,
                            color: Colors.blue.withOpacity(0.2),
                            borderColor: Colors.blue,
                            borderStrokeWidth: 2,
                          ),
                        ],
                      ),
                      if (_currentLocation != null)
                        MarkerLayer(
                          markers: [
                            Marker(
                              width: 40,
                              height: 40,
                              point: _currentLocation!,
                              child: const Icon(Icons.my_location, color: Colors.blue, size: 30),
                            ),
                          ],
                        ),
                      MarkerLayer(
                        markers: _buildMarkers(),
                      ),
                    ],
                  ),
                  
                  Positioned(
                    top: 16,
                    left: 16,
                    right: 16,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 8),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildStatItem('Total', _slots.length.toString(), Colors.blue),
                          _buildStatItem('Available', availableCount.toString(), Colors.green),
                          _buildStatItem('Taken', takenCount.toString(), Colors.red),
                          _buildStatItem('Booked', bookedCount.toString(), Colors.orange),
                        ],
                      ),
                    ),
                  ),
                  
                  Positioned(
                    bottom: 16,
                    right: 16,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 8),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Legend', style: TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          _buildLegendItem(Colors.green, 'Available'),
                          _buildLegendItem(Colors.red, 'Taken'),
                          _buildLegendItem(Colors.orange, 'Booked'),
                          _buildLegendItem(Colors.blue, 'Reserved'),
                        ],
                      ),
                    ),
                  ),
                  
                  Positioned(
                    bottom: 16,
                    left: 16,
                    child: FloatingActionButton.small(
                      onPressed: () {
                        if (_currentLocation != null) {
                          _mapController.move(_currentLocation!, 16.0);
                        } else {
                          _mapController.move(campusLocation, 16.0);
                        }
                      },
                      child: const Icon(Icons.center_focus_strong),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color)),
        Text(label, style: const TextStyle(fontSize: 10)),
      ],
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontSize: 10)),
        ],
      ),
    );
  }
}