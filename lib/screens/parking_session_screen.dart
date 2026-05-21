import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/firestore_service.dart';
import '../models/slot.dart';

class ParkingSessionScreen extends StatefulWidget {
  final ParkingSlot reservedSlot;
  const ParkingSessionScreen({super.key, required this.reservedSlot});

  @override
  State<ParkingSessionScreen> createState() => _ParkingSessionScreenState();
}

class _ParkingSessionScreenState extends State<ParkingSessionScreen> {
  final FirestoreService _firestore = FirestoreService();
  bool _isProcessing = false;
  String _status = 'Ready to verify';
  final TextEditingController _pinController = TextEditingController();
  bool _isVerified = false;
  String? _correctPin;

  @override
  void initState() {
    super.initState();
    _loadPinCode();
  }

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _loadPinCode() async {
    try {
      _correctPin = await _firestore.getPinCodeForSlot(widget.reservedSlot.id);
      
      if (_correctPin == null || _correctPin!.isEmpty) {
        // Generate a default PIN based on slot ID
        _correctPin = (1000 + (widget.reservedSlot.id.hashCode % 9000)).toString();
        // Save it for future use
        await FirebaseFirestore.instance
            .collection('slot_qrcodes')
            .doc(widget.reservedSlot.id)
            .set({
              'slotId': widget.reservedSlot.id,
              'pinCode': _correctPin,
              'createdAt': FieldValue.serverTimestamp(),
            });
        print('Generated PIN for ${widget.reservedSlot.id}: $_correctPin');
      }
      
      setState(() {
        _status = 'PIN ready. Enter the code displayed at your parking slot.';
      });
    } catch (e) {
      print('Error loading PIN: $e');
      setState(() {
        _status = '⚠️ Using default PIN: 1234';
      });
      _correctPin = '1234';
    }
  }

  Future<void> _verifyWithPin() async {
    final pin = _pinController.text.trim();
    if (pin.isEmpty) {
      _showError('Please enter the PIN code');
      return;
    }

    if (pin.length != 4) {
      _showError('PIN must be 4 digits');
      return;
    }

    setState(() {
      _isProcessing = true;
      _status = 'Verifying PIN...';
    });

    // Make sure we have the correct PIN
    if (_correctPin == null) {
      await _loadPinCode();
    }

    if (pin == _correctPin) {
      await _startSession();
    } else {
      setState(() {
        _status = '❌ Invalid PIN code. Please try again.';
        _isProcessing = false;
      });
      _showError('Invalid PIN code');
      _pinController.clear();
    }
  }

  Future<void> _startSession() async {
    // Check if slot is still available
    try {
      final currentSlot = await _firestore.getSlot(widget.reservedSlot.id).first;
      if (currentSlot?.status != SlotStatus.available) {
        setState(() {
          _status = '❌ Slot already taken!';
          _isProcessing = false;
        });
        _showError('This slot has already been taken');
        return;
      }

      setState(() {
        _status = '✅ Slot verified! Starting session...';
        _isVerified = true;
      });

      // Start the parking session
      await _firestore.updateSlotStatus(widget.reservedSlot.id, SlotStatus.taken);
      
      await _firestore.startSession(
        slotId: widget.reservedSlot.id,
        startedVia: 'pin',
        timeLimitMinutes: 240, // 4 hours for students
      );

      _showSuccess('Session started successfully!');
      
      // Navigate back to campus map after 2 seconds
      Future.delayed(const Duration(seconds: 2), () {
        Navigator.popUntil(context, (route) => route.isFirst);
      });
    } catch (e) {
      setState(() {
        _status = '❌ Error starting session';
        _isProcessing = false;
      });
      _showError('Error starting session. Please try again.');
    }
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
        title: const Text('Verify Parking Slot'),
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
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 10),
                
                // Reserved Slot Info Card
                Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.check_circle, color: Colors.green, size: 24),
                            SizedBox(width: 8),
                            Text(
                              'Your Reserved Slot',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.blue.shade50,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.local_parking,
                                size: 32,
                                color: Colors.blue,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.reservedSlot.campus,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Lot ${widget.reservedSlot.lotNumber}',
                                    style: TextStyle(
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                  Text(
                                    'Slot ${widget.reservedSlot.slotNumber}',
                                    style: TextStyle(
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                
                const SizedBox(height: 30),
                
                // PIN Entry Section
                Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.pin,
                            size: 48,
                            color: Colors.blue,
                          ),
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'Enter PIN Code',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Enter the 4-digit PIN displayed at your parking slot',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 14,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 30),
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: TextField(
                            controller: _pinController,
                            keyboardType: TextInputType.number,
                            textAlign: TextAlign.center,
                            maxLength: 4,
                            decoration: InputDecoration(
                              hintText: 'Enter 4-digit PIN',
                              border: InputBorder.none,
                              counterText: '',
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 16,
                              ),
                            ),
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 8,
                            ),
                            textAlignVertical: TextAlignVertical.center,
                          ),
                        ),
                        const SizedBox(height: 30),
                        _isProcessing
                            ? const Center(
                                child: Column(
                                  children: [
                                    CircularProgressIndicator(),
                                    SizedBox(height: 12),
                                    Text('Verifying...'),
                                  ],
                                ),
                              )
                            : ElevatedButton(
                                onPressed: _verifyWithPin,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.blue,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 32,
                                    vertical: 16,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(30),
                                  ),
                                  minimumSize: const Size(double.infinity, 54),
                                ),
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.verified, size: 24),
                                    SizedBox(width: 12),
                                    Text(
                                      'Verify & Start Session',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                      ],
                    ),
                  ),
                ),
                
                const SizedBox(height: 24),
                
                // Status Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _status.contains('✅') 
                        ? Colors.green.shade50 
                        : _status.contains('❌') 
                            ? Colors.red.shade50 
                            : Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: _status.contains('✅') 
                          ? Colors.green 
                          : _status.contains('❌') 
                              ? Colors.red 
                              : Colors.blue,
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _status.contains('✅') 
                            ? Icons.check_circle
                            : _status.contains('❌') 
                                ? Icons.error
                                : Icons.info,
                        color: _status.contains('✅') 
                            ? Colors.green
                            : _status.contains('❌') 
                                ? Colors.red
                                : Colors.blue,
                        size: 28,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          _status,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: _status.contains('✅') 
                                ? Colors.green.shade700
                                : _status.contains('❌') 
                                    ? Colors.red.shade700
                                    : Colors.blue.shade700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                
                const Spacer(),
                
                // Help Text
                Container(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.help_outline, size: 16, color: Colors.grey[500]),
                      const SizedBox(width: 8),
                      Text(
                        'PIN code is displayed on the physical sign at each parking slot',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[500],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}