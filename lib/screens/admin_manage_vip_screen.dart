import 'dart:math';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../models/campus.dart';

class AdminManageVIPScreen extends StatefulWidget {
  const AdminManageVIPScreen({super.key});

  @override
  State<AdminManageVIPScreen> createState() => _AdminManageVIPScreenState();
}

class _AdminManageVIPScreenState extends State<AdminManageVIPScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _surnameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _vehiclePlateController = TextEditingController();
  String _selectedCampus = 'Steve Biko Campus';
  String? _selectedSlotId;
  String? _selectedSlotNumber;
  int _selectedType = 0;
  bool _isSubmitting = false;
  
  final List<String> _campuses = Campus.getAllCampusNames();

  @override
  void dispose() {
    _nameController.dispose();
    _surnameController.dispose();
    _emailController.dispose();
    _vehiclePlateController.dispose();
    super.dispose();
  }

  String _generatePinCode() {
    final random = Random();
    return (100000 + random.nextInt(900000)).toString();
  }

  String _generateSlotId(String slotNumber, String campusName) {
    final slotNum = int.parse(slotNumber.replaceAll('P', ''));
    String lotNumber;
    if (slotNum <= 30) {
      lotNumber = 'P1';
    } else if (slotNum <= 40) {
      lotNumber = 'P2';
    } else {
      lotNumber = 'P3';
    }
    
    String campusCode;
    if (campusName.contains('Steve Biko')) {
      campusCode = 'SB';
    } else if (campusName.contains('ML Sultan')) {
      campusCode = 'ML';
    } else if (campusName.contains('Ritson')) {
      campusCode = 'RC';
    } else if (campusName.contains('City')) {
      campusCode = 'CC';
    } else {
      campusCode = 'BF';
    }
    
    final formattedSlotNum = slotNum.toString().padLeft(3, '0');
    return '$campusCode-$lotNumber-$formattedSlotNum';
  }

  bool _isValidVipSlot(String slotNumber) {
    final slotNum = int.tryParse(slotNumber.replaceAll('P', '')) ?? 0;
    return slotNum >= 41 && slotNum <= 50;
  }

  Future<void> _addVIPMember() async {
    if (_nameController.text.trim().isEmpty ||
        _surnameController.text.trim().isEmpty ||
        _emailController.text.trim().isEmpty ||
        _selectedSlotNumber == null) {
      _showError('Please fill all fields and select a slot');
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final pinCode = _generatePinCode();
      final slotId = _generateSlotId(_selectedSlotNumber!, _selectedCampus);
      
      final qrData = {
        'memberId': DateTime.now().millisecondsSinceEpoch.toString(),
        'name': _nameController.text.trim(),
        'surname': _surnameController.text.trim(),
        'email': _emailController.text.trim(),
        'vehiclePlate': _vehiclePlateController.text.trim().toUpperCase(),
        'campus': _selectedCampus,
        'slotNumber': _selectedSlotNumber,
        'pinCode': pinCode,
        'type': _selectedType,
      };
      final qrCodeData = qrData.toString();
      
      final memberId = DateTime.now().millisecondsSinceEpoch.toString();
      
      await FirebaseFirestore.instance.collection('vip_members').doc(memberId).set({
        'name': _nameController.text.trim(),
        'surname': _surnameController.text.trim(),
        'email': _emailController.text.trim(),
        'vehiclePlate': _vehiclePlateController.text.trim().toUpperCase(),
        'type': _selectedType,
        'campus': _selectedCampus,
        'slotNumber': _selectedSlotNumber,
        'slotId': slotId,
        'pinCode': pinCode,
        'qrCodeData': qrCodeData,
        'isActive': true,
        'createdAt': FieldValue.serverTimestamp(),
      });
      
      await FirebaseFirestore.instance
          .collection('parking_slots')
          .doc(slotId)
          .update({
            'status': '2',
            'reservedFor': memberId,
            'reservedForName': '${_nameController.text.trim()} ${_surnameController.text.trim()}',
          });
      
      _showSuccess('VIP Member added successfully!');
      _showQRCodeDialog(qrCodeData, pinCode);
      
      _nameController.clear();
      _surnameController.clear();
      _emailController.clear();
      _vehiclePlateController.clear();
      setState(() {
        _selectedSlotId = null;
        _selectedSlotNumber = null;
        _isSubmitting = false;
      });
      
    } catch (e) {
      _showError('Failed to add member: $e');
      setState(() => _isSubmitting = false);
    }
  }

  void _showQRCodeDialog(String qrData, String pinCode) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.qr_code, size: 50, color: Colors.blue),
              const SizedBox(height: 16),
              const Text(
                'VIP Member Credentials',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.blue, width: 2),
                ),
                child: QrImageView(
                  data: qrData,
                  version: QrVersions.auto,
                  size: 180,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    const Text('PIN Code:', style: TextStyle(fontWeight: FontWeight.bold)),
                    Text(
                      pinCode,
                      style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, letterSpacing: 4),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Give this PIN and QR code to the VIP member.\nThey will use this to access their reserved slot daily.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Manage VIP Members'),
          backgroundColor: Colors.red.shade700,
          foregroundColor: Colors.white,
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.person_add), text: 'Add Member'),
              Tab(icon: Icon(Icons.people), text: 'VIP List'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildAddMemberTab(),
            _buildMembersListTab(),
          ],
        ),
      ),
    );
  }

  Widget _buildAddMemberTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Card(
            elevation: 4,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const Icon(Icons.person_add, size: 50, color: Colors.blue),
                  const SizedBox(height: 16),
                  const Text('Add VIP Member', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 20),
                  
                  TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'First Name',
                      prefixIcon: Icon(Icons.person),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  TextField(
                    controller: _surnameController,
                    decoration: const InputDecoration(
                      labelText: 'Surname',
                      prefixIcon: Icon(Icons.person_outline),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  TextField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      prefixIcon: Icon(Icons.email),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  TextField(
                    controller: _vehiclePlateController,
                    decoration: const InputDecoration(
                      labelText: 'Vehicle Number Plate',
                      prefixIcon: Icon(Icons.directions_car),
                      border: OutlineInputBorder(),
                      helperText: 'e.g., ABC123GP',
                    ),
                    textCapitalization: TextCapitalization.characters,
                  ),
                  const SizedBox(height: 16),
                  
                  DropdownButtonFormField<int>(
                    initialValue: _selectedType,
                    items: const [
                      DropdownMenuItem(value: 0, child: Text('HOD')),
                      DropdownMenuItem(value: 1, child: Text('Manager')),
                      DropdownMenuItem(value: 2, child: Text('Senior Staff')),
                      DropdownMenuItem(value: 3, child: Text('Permanent Guest')),
                    ],
                    onChanged: (value) => setState(() => _selectedType = value!),
                    decoration: const InputDecoration(
                      labelText: 'Member Type',
                      prefixIcon: Icon(Icons.assignment_ind),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  DropdownButtonFormField<String>(
                    initialValue: _selectedCampus,
                    items: _campuses.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedCampus = value!;
                        _selectedSlotId = null;
                        _selectedSlotNumber = null;
                      });
                    },
                    decoration: const InputDecoration(
                      labelText: 'Campus',
                      prefixIcon: Icon(Icons.business),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('parking_slots')
                        .where('campus', isEqualTo: _selectedCampus)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      
                      final slots = snapshot.data?.docs ?? [];
                      final availableSlots = slots.where((doc) {
                        final data = doc.data() as Map<String, dynamic>;
                        final status = data['status'];
                        final slotNumber = data['slotNumber']?.toString() ?? '';
                        final slotNum = int.tryParse(slotNumber.replaceAll('P', '')) ?? 0;
                        return (status == '0' || status == '2') && slotNum >= 41 && slotNum <= 50;
                      }).toList();
                      
                      if (availableSlots.isEmpty) {
                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.orange),
                            borderRadius: BorderRadius.circular(8),
                            color: Colors.orange.shade50,
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.warning, color: Colors.orange),
                              SizedBox(width: 8),
                              Expanded(child: Text('No VIP slots available (P41-P50 only)')),
                            ],
                          ),
                        );
                      }
                      
                      return DropdownButtonFormField<String>(
                        initialValue: _selectedSlotNumber,
                        hint: const Text('Select a slot (P41-P50)'),
                        items: availableSlots.map((doc) {
                          final data = doc.data() as Map<String, dynamic>;
                          final slotNumber = data['slotNumber']?.toString() ?? 'N/A';
                          final status = data['status'] == '0' ? 'Available' : 'Reserved';
                          return DropdownMenuItem<String>(
                            value: slotNumber,
                            child: Text('$slotNumber - $status'),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value != null) {
                            final selectedDoc = availableSlots.firstWhere(
                              (doc) => (doc.data() as Map<String, dynamic>)['slotNumber']?.toString() == value
                            );
                            setState(() {
                              _selectedSlotNumber = value;
                              _selectedSlotId = selectedDoc.id;
                            });
                          }
                        },
                        decoration: const InputDecoration(
                          labelText: 'Select Slot (P41-P50 only)',
                          prefixIcon: Icon(Icons.local_parking),
                          border: OutlineInputBorder(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                  
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: _isSubmitting
                        ? const Center(child: CircularProgressIndicator())
                        : ElevatedButton.icon(
                            onPressed: _addVIPMember,
                            icon: const Icon(Icons.add),
                            label: const Text('Add VIP Member'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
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
        ],
      ),
    );
  }

  Widget _buildMembersListTab() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('vip_members')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        
        final members = snapshot.data?.docs ?? [];
        
        if (members.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.people, size: 64, color: Colors.grey),
                SizedBox(height: 16),
                Text('No VIP members', style: TextStyle(fontSize: 18)),
                SizedBox(height: 8),
                Text('Add HODs and Managers to get started', style: TextStyle(color: Colors.grey)),
              ],
            ),
          );
        }
        
        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: members.length,
          itemBuilder: (context, index) {
            final doc = members[index];
            final data = doc.data() as Map<String, dynamic>;
            final isActive = data['isActive'] ?? true;
            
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
                            color: isActive ? Colors.green : Colors.red,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            isActive ? 'ACTIVE' : 'INACTIVE',
                            style: const TextStyle(color: Colors.white, fontSize: 10),
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade100,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _getTypeText(data['type'] ?? 0),
                            style: const TextStyle(fontSize: 10, color: Colors.blue),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${data['name']} ${data['surname']}',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    Text(data['email'] ?? 'No email'),
                    Text('Vehicle: ${data['vehiclePlate'] ?? 'N/A'}'),
                    Text('Campus: ${data['campus']}'),
                    Text('Slot: ${data['slotNumber']}'),
                    Text('PIN: ${data['pinCode']}', style: const TextStyle(fontFamily: 'monospace')),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              _showQRCodeDialog(data['qrCodeData'] ?? '', data['pinCode'] ?? '');
                            },
                            icon: const Icon(Icons.qr_code),
                            label: const Text('View QR'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              await FirebaseFirestore.instance
                                  .collection('vip_members')
                                  .doc(doc.id)
                                  .update({'isActive': !isActive});
                              setState(() {});
                            },
                            icon: Icon(isActive ? Icons.block : Icons.check_circle),
                            label: Text(isActive ? 'Deactivate' : 'Activate'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isActive ? Colors.red : Colors.green,
                            ),
                          ),
                        ),
                      ],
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

  String _getTypeText(int type) {
    switch (type) {
      case 0: return 'HOD';
      case 1: return 'Manager';
      case 2: return 'Senior Staff';
      case 3: return 'Permanent Guest';
      default: return 'Member';
    }
  }
}