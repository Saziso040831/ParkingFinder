import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/campus.dart';
import 'time_selection_screen.dart';

class ParkingSlotsScreen extends StatefulWidget {
  final Campus campus;
  const ParkingSlotsScreen({super.key, required this.campus});

  @override
  State<ParkingSlotsScreen> createState() => _ParkingSlotsScreenState();
}

class _ParkingSlotsScreenState extends State<ParkingSlotsScreen> {
  String _selectedCategory = 'All';
  bool _hasDisability = false;
  String _userType = 'student';
  List<Map<String, dynamic>> _slots = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _loadSlots();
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
          _hasDisability = data['hasDisability'] ?? false;
          _userType = data['userType'] ?? 'student';
        });
      }
    }
  }

  Future<void> _loadSlots() async {
    setState(() => _isLoading = true);
    
    final snapshot = await FirebaseFirestore.instance
        .collection('parking_slots')
        .where('campus', isEqualTo: widget.campus.displayName)
        .get();
    
    setState(() {
      _slots = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return {
          'id': doc.id,
          'slotNumber': data['slotNumber'] ?? 'N/A',
          'lotNumber': data['lotNumber'] ?? 'N/A',
          'isClosed': data['isClosed'] == true,
          'closedReason': data['closedReason'] ?? '',
          'status': data['status'] ?? '0',
          'type': data['type'] ?? '0',
        };
      }).toList();
      _isLoading = false;
    });
  }

  List<Map<String, dynamic>> _getFilteredSlots() {
    List<Map<String, dynamic>> filtered = List.from(_slots);
    
    if (_selectedCategory != 'All') {
      if (_selectedCategory == 'Available') {
        filtered = filtered.where((s) => s['status'] == '0').toList();
      } else if (_selectedCategory == 'Disabled') {
        filtered = filtered.where((s) {
          final num = int.parse(s['slotNumber'].toString().replaceAll('P', ''));
          return (num > 30 && num <= 40) && s['status'] == '0';
        }).toList();
      }
    }
    
    return filtered;
  }

  bool _canBookSlot(Map<String, dynamic> slot) {
    final slotNum = int.parse(slot['slotNumber'].toString().replaceAll('P', ''));
    final status = slot['status'];
    
    // Reserved slots (P41-P50) cannot be booked by anyone
    if (slotNum > 40) return false;
    
    // Disabled slots (P31-P40) can only be booked by users with disability
    if (slotNum > 30 && slotNum <= 40 && !_hasDisability) return false;
    
    // Student slots can be booked by anyone without disability
    if (slotNum <= 30 && _hasDisability) return false;
    
    // Check if slot is closed
    if (slot['isClosed'] == true) return false;
    
    // Check if slot is taken or booked
    if (status == '1') return false;  // Taken
    if (status == '2') return false;  // Booked/Reserved
    
    return status == '0';
  }

  String _getSlotStatusText(Map<String, dynamic> slot) {
    final slotNum = int.parse(slot['slotNumber'].toString().replaceAll('P', ''));
    final status = slot['status'];
    
    if (slot['isClosed'] == true) return 'CLOSED';
    if (status == '1') return 'TAKEN';
    if (status == '2') return 'BOOKED';
    if (slotNum > 40) return 'RESERVED';
    if (slotNum > 30 && slotNum <= 40 && !_hasDisability) return 'DISABLED ONLY';
    if (slotNum <= 30 && _hasDisability) return 'STUDENT ONLY';
    return 'AVAILABLE';
  }

  Color _getSlotStatusColor(Map<String, dynamic> slot) {
    final slotNum = int.parse(slot['slotNumber'].toString().replaceAll('P', ''));
    final status = slot['status'];
    
    if (slot['isClosed'] == true) return Colors.red;
    if (status == '1') return Colors.red;      // Taken
    if (status == '2') return Colors.orange;   // Booked/Reserved
    if (slotNum > 40) return Colors.orange;
    if (slotNum > 30 && slotNum <= 40 && !_hasDisability) return Colors.purple;
    if (slotNum <= 30 && _hasDisability) return Colors.blue;
    return Colors.green;
  }

  @override
  Widget build(BuildContext context) {
    final filteredSlots = _getFilteredSlots();

    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.campus.displayName} - Parking Slots'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(50),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: Colors.blue,
            child: Row(
              children: [
                const Text(
                  'Filter: ',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 8),
                _buildFilterChip('All'),
                const SizedBox(width: 8),
                _buildFilterChip('Available'),
                const SizedBox(width: 8),
                _buildFilterChip('Disabled'),
              ],
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          // Legend
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Wrap(
              spacing: 16,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                _buildLegendItem(Colors.green, 'Available'),
                _buildLegendItem(Colors.red, 'Taken'),
                _buildLegendItem(Colors.orange, 'Booked'),
                _buildLegendItem(Colors.purple, 'Disabled Only'),
                _buildLegendItem(Colors.blue, 'Student Only'),
              ],
            ),
          ),
          
          // Slots Grid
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
                    itemCount: filteredSlots.length,
                    itemBuilder: (context, index) {
                      final slot = filteredSlots[index];
                      final canBook = _canBookSlot(slot);
                      final statusText = _getSlotStatusText(slot);
                      
                      return GestureDetector(
                        onTap: canBook
                            ? () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => TimeSelectionScreen(
                                      campus: widget.campus,
                                      selectedSlot: slot,
                                    ),
                                  ),
                                );
                              }
                            : null,
                        child: Container(
                          decoration: BoxDecoration(
                            color: _getSlotStatusColor(slot).withOpacity(0.8),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _getSlotStatusColor(slot),
                              width: 2,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                slot['slotNumber'].toString().startsWith('P') && 
                                    int.parse(slot['slotNumber'].toString().replaceAll('P', '')) > 30 && 
                                    int.parse(slot['slotNumber'].toString().replaceAll('P', '')) <= 40
                                    ? Icons.accessible 
                                    : Icons.local_parking,
                                color: Colors.white,
                                size: 24,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                slot['slotNumber'].toString(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                statusText,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          
          // Info Banner
          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.orange.shade100,
            child: Row(
              children: [
                const Icon(Icons.info, color: Colors.orange),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _hasDisability
                        ? 'You have disability access. You can book P31-P40 slots.'
                        : 'You can book P1-P30 slots only. P31-P40 are for disabled users. P41-P50 are reserved.',
                    style: TextStyle(fontSize: 12, color: Colors.orange.shade800),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label) {
    bool isSelected = _selectedCategory == label;
    Color backgroundColor;
    Color textColor;
    
    if (isSelected) {
      backgroundColor = Colors.white;
      textColor = Colors.blue;
    } else {
      backgroundColor = Colors.white.withOpacity(0.3);
      textColor = Colors.white;
    }
    
    return FilterChip(
      label: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: 12,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _selectedCategory = selected ? label : 'All';
        });
      },
      backgroundColor: backgroundColor,
      selectedColor: Colors.white,
      checkmarkColor: Colors.blue,
      side: BorderSide.none,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 10),
        ),
      ],
    );
  }
}