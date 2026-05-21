import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ReportIssueScreen extends StatefulWidget {
  const ReportIssueScreen({super.key});

  @override
  State<ReportIssueScreen> createState() => _ReportIssueScreenState();
}

class _ReportIssueScreenState extends State<ReportIssueScreen> {
  final _slotController = TextEditingController();
  String _selectedIssue = 'Illegal Parking';
  final _descriptionController = TextEditingController();
  bool _isSubmitting = false;

  final List<String> _issueTypes = [
    'Illegal Parking',
    'Damaged Slot',
    'Blocked Access',
    'Faded Markings',
    'Abandoned Vehicle',
    'Lighting Issue',
    'Security Concern',
    'Other',
  ];

  final List<String> _campuses = [
    'Steve Biko Campus',
    'ML Sultan Campus',
    'Ritson Campus',
  ];
  String _selectedCampus = 'Steve Biko Campus';

  Future<void> _submitReport() async {
    if (_slotController.text.isEmpty) {
      _showError('Please enter the slot number');
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      
      await FirebaseFirestore.instance.collection('reports').add({
        'slotId': _slotController.text.trim(),
        'campus': _selectedCampus,
        'issueType': _selectedIssue,
        'description': _descriptionController.text.trim(),
        'userId': user?.uid,
        'userEmail': user?.email,
        'timestamp': FieldValue.serverTimestamp(),
        'status': 'pending',
      });

      _showSuccess('Report submitted successfully');
      _slotController.clear();
      _descriptionController.clear();
      setState(() {
        _selectedIssue = 'Illegal Parking';
      });
      
      Future.delayed(const Duration(seconds: 2), () {
        Navigator.pop(context);
      });
    } catch (e) {
      _showError('Failed to submit report: $e');
    }

    setState(() => _isSubmitting = false);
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Report Issue'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.blue.shade50, Colors.white],
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.report,
                  size: 60,
                  color: Colors.orange,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Report a Parking Issue',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Help us improve the parking experience',
                style: TextStyle(color: Colors.grey[600]),
              ),
              const SizedBox(height: 30),
              
              Card(
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      // Campus Selection
                      DropdownButtonFormField(
                        initialValue: _selectedCampus,
                        items: _campuses.map((campus) {
                          return DropdownMenuItem(
                            value: campus,
                            child: Text(campus),
                          );
                        }).toList(),
                        onChanged: (value) => setState(() => _selectedCampus = value!),
                        decoration: const InputDecoration(
                          labelText: 'Campus',
                          prefixIcon: Icon(Icons.business),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      
                      // Slot Number
                      TextField(
                        controller: _slotController,
                        decoration: const InputDecoration(
                          labelText: 'Slot Number (e.g., P14 or SB-P1-014)',
                          prefixIcon: Icon(Icons.local_parking),
                          border: OutlineInputBorder(),
                          helperText: 'Enter the specific parking slot number',
                        ),
                      ),
                      const SizedBox(height: 16),
                      
                      // Issue Type
                      DropdownButtonFormField(
                        initialValue: _selectedIssue,
                        items: _issueTypes.map((issue) {
                          return DropdownMenuItem(
                            value: issue,
                            child: Text(issue),
                          );
                        }).toList(),
                        onChanged: (value) => setState(() => _selectedIssue = value!),
                        decoration: const InputDecoration(
                          labelText: 'Issue Type',
                          prefixIcon: Icon(Icons.warning),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      
                      // Description
                      TextField(
                        controller: _descriptionController,
                        decoration: const InputDecoration(
                          labelText: 'Description (optional)',
                          prefixIcon: Icon(Icons.description),
                          border: OutlineInputBorder(),
                          alignLabelWithHint: true,
                        ),
                        maxLines: 4,
                      ),
                      const SizedBox(height: 24),
                      
                      // Submit Button
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: _isSubmitting
                            ? const Center(child: CircularProgressIndicator())
                            : ElevatedButton.icon(
                                onPressed: _submitReport,
                                icon: const Icon(Icons.send),
                                label: const Text(
                                  'Submit Report',
                                  style: TextStyle(fontSize: 16),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.orange,
                                  foregroundColor: Colors.white,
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
              
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info, color: Colors.blue),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'What happens after reporting?',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '• Reports are reviewed by campus security\n'
                            '• You will be notified once resolved\n'
                            '• Urgent issues are addressed immediately',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.blue.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}