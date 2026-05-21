import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  User? get user => FirebaseAuth.instance.currentUser;
  Map<String, dynamic> _userData = {};
  bool _isLoading = true;
  bool _isEditing = false;
  
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _surnameController = TextEditingController();
  final TextEditingController _vehiclePlateController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _surnameController.dispose();
    _vehiclePlateController.dispose();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    if (user == null) {
      setState(() {
        _isLoading = false;
      });
      return;
    }
    
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user!.uid)
          .get();
      
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        setState(() {
          _userData = data;
          _nameController.text = data['name']?.toString() ?? '';
          _surnameController.text = data['surname']?.toString() ?? '';
          _vehiclePlateController.text = data['vehiclePlate']?.toString() ?? '';
          _isLoading = false;
        });
      } else {
        // Create default user data if doesn't exist
        final defaultData = {
          'name': user?.displayName?.split(' ').first ?? 'User',
          'surname': user?.displayName?.split(' ').last ?? '',
          'email': user?.email ?? '',
          'hasDisability': false,
          'userType': 'student',
          'vehiclePlate': '',
          'outstandingFine': 0,
          'createdAt': FieldValue.serverTimestamp(),
        };
        
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user!.uid)
            .set(defaultData);
        
        setState(() {
          _userData = defaultData;
          _nameController.text = defaultData['name'].toString();
          _surnameController.text = defaultData['surname'].toString();
          _vehiclePlateController.text = defaultData['vehiclePlate'].toString();
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading user data: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveChanges() async {
    if (user == null) return;
    
    setState(() => _isLoading = true);
    
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user!.uid)
          .update({
            'name': _nameController.text.trim(),
            'surname': _surnameController.text.trim(),
            'vehiclePlate': _vehiclePlateController.text.trim().toUpperCase(),
          });
      
      final newDisplayName = '${_nameController.text.trim()} ${_surnameController.text.trim()}';
      await user!.updateDisplayName(newDisplayName);
      await user!.reload();
      
      setState(() {
        _userData['name'] = _nameController.text.trim();
        _userData['surname'] = _surnameController.text.trim();
        _userData['vehiclePlate'] = _vehiclePlateController.text.trim().toUpperCase();
        _isEditing = false;
        _isLoading = false;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated successfully'), backgroundColor: Colors.green),
      );
    } catch (e) {
      print('Error saving profile: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: ${e.toString()}'), backgroundColor: Colors.red),
      );
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          if (!_isEditing)
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () => setState(() => _isEditing = true),
            ),
        ],
      ),
      body: _isEditing
          ? _buildEditForm()
          : _buildProfileView(),
    );
  }

  Widget _buildProfileView() {
    final outstandingFine = _userData['outstandingFine'] ?? 0;
    final name = _userData['name']?.toString() ?? 'User';
    final surname = _userData['surname']?.toString() ?? '';
    final email = user?.email ?? _userData['email']?.toString() ?? 'N/A';
    final vehiclePlate = _userData['vehiclePlate']?.toString() ?? 'Not set';
    final userType = (_userData['userType']?.toString() ?? 'student').toUpperCase();
    final hasDisability = _userData['hasDisability'] == true;
    
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const SizedBox(height: 20),
          CircleAvatar(
            radius: 60,
            backgroundColor: Colors.blue.shade100,
            child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : 'U',
              style: const TextStyle(fontSize: 50, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 20),
          Card(
            elevation: 4,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _buildInfoRow('Full Name', '$name $surname', Icons.person),
                  const Divider(),
                  _buildInfoRow('Email', email, Icons.email),
                  const Divider(),
                  _buildInfoRow('Vehicle Plate', vehiclePlate, Icons.directions_car),
                  const Divider(),
                  _buildInfoRow('User Type', userType, 
                      userType == 'DISABLED' ? Icons.accessible : Icons.school),
                  const Divider(),
                  _buildInfoRow('Disability Access', hasDisability ? 'Yes' : 'No', Icons.health_and_safety),
                  const Divider(),
                  _buildInfoRow('Outstanding Fine', 'R$outstandingFine', 
                      outstandingFine > 0 ? Icons.warning : Icons.money_off, 
                      color: outstandingFine > 0 ? Colors.red : Colors.green),
                  const Divider(),
                  _buildInfoRow('Member Since', _formatDate(_userData['createdAt']?.toDate()), Icons.calendar_today),
                ],
              ),
            ),
          ),
          if (outstandingFine > 0)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.warning, color: Colors.red),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'You have an outstanding fine. Please pay at the gate before your next booking.',
                        style: TextStyle(color: Colors.red),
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

  Widget _buildEditForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const SizedBox(height: 20),
          const Icon(Icons.edit, size: 80, color: Colors.blue),
          const SizedBox(height: 20),
          Card(
            elevation: 4,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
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
                    controller: _vehiclePlateController,
                    decoration: const InputDecoration(
                      labelText: 'Vehicle Number Plate',
                      prefixIcon: Icon(Icons.directions_car),
                      border: OutlineInputBorder(),
                      helperText: 'e.g., ABC123GP',
                    ),
                    textCapitalization: TextCapitalization.characters,
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => setState(() => _isEditing = false),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _saveChanges,
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                          child: const Text('Save Changes'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, IconData icon, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: color ?? Colors.blue),
          const SizedBox(width: 12),
          SizedBox(width: 120, child: Text(label, style: const TextStyle(fontWeight: FontWeight.w500))),
          const Text(':'),
          const SizedBox(width: 12),
          Expanded(child: Text(value, style: TextStyle(color: color))),
        ],
      ),
    );
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'N/A';
    return '${date.day}/${date.month}/${date.year}';
  }
}