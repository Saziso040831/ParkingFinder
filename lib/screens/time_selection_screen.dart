import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'main_app_screen.dart';
import '../models/campus.dart';

class TimeSelectionScreen extends StatefulWidget {
  final Campus campus;
  final Map<String, dynamic> selectedSlot;
  
  const TimeSelectionScreen({
    super.key, 
    required this.campus,
    required this.selectedSlot,
  });

  @override
  State<TimeSelectionScreen> createState() => _TimeSelectionScreenState();
}

class _TimeSelectionScreenState extends State<TimeSelectionScreen> {
  TimeOfDay _startTime = const TimeOfDay(hour: 7, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 17, minute: 0);
  bool _isBooking = false;
  bool _agreedToRules = false;

  final int _minHour = 7;
  final int _maxHour = 24;

  final String _rulesText = '''
PARKING RULES AND PENALTIES:

1. OVERSTAY PENALTY: R200 per day
   - If you exceed your allocated parking time
   - Fine applies for each day of overstay

2. WRONG PARKING PENALTY: R100
   - Parking in a slot not assigned to you
   - Parking in disabled slot without permit

3. NO-SHOW PENALTY: R200
   - If you don't show up within 15 minutes of your booking start time
   - Booking will be automatically cancelled

4. ONE BOOKING PER DAY
   - You can only book one parking slot per day
   - Multiple bookings on the same day are not allowed

5. Payment Requirements
   - Outstanding fines must be paid at the gate before your next booking
''';

  Future<void> _selectStartTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _startTime,
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
          child: child!,
        );
      },
    );
    
    if (picked != null && picked != _startTime) {
      if (picked.hour < _minHour || picked.hour >= _maxHour) {
        _showError('Please select a time between 7:00 AM and 12:00 AM');
        return;
      }
      
      setState(() {
        _startTime = picked;
        var endHour = _startTime.hour + 1;
        if (endHour >= _maxHour) {
          endHour = _maxHour - 1;
        }
        _endTime = TimeOfDay(hour: endHour, minute: _startTime.minute);
      });
    }
  }

  Future<void> _selectEndTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _endTime,
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
          child: child!,
        );
      },
    );
    
    if (picked != null && picked != _endTime) {
      if (picked.hour < _minHour || picked.hour > _maxHour) {
        _showError('Please select a time between 7:00 AM and 12:00 AM');
        return;
      }
      
      int duration = picked.hour - _startTime.hour;
      if (duration <= 0) {
        _showError('End time must be after start time');
        return;
      }
      if (duration > 10) {
        _showError('Maximum parking duration is 10 hours');
        return;
      }
      
      setState(() {
        _endTime = picked;
      });
    }
  }

  void _showRulesDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Parking Rules & Penalties'),
        content: SingleChildScrollView(
          child: Text(_rulesText, style: const TextStyle(fontSize: 14)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  String _generateSlotId(String slotNumber, String campusName, String campusCode) {
    final slotNum = int.parse(slotNumber.replaceAll('P', ''));
    
    String lotNumber;
    if (slotNum <= 30) {
      lotNumber = 'P1';
    } else if (slotNum <= 40) {
      lotNumber = 'P2';
    } else {
      lotNumber = 'P3';
    }
    
    final formattedSlotNum = slotNum.toString().padLeft(3, '0');
    
    return '$campusCode-$lotNumber-$formattedSlotNum';
  }

  Future<void> _confirmBooking() async {
    if (!_agreedToRules) {
      _showError('Please agree to the parking rules before booking');
      return;
    }
    
    setState(() => _isBooking = true);
    
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('User not logged in');
      
      // Check if user already has an active booking today
      final today = DateTime.now();
      final existingBookings = await FirebaseFirestore.instance
          .collection('bookings')
          .where('userId', isEqualTo: user.uid)
          .where('status', isEqualTo: 'active')
          .get();

      final hasActiveToday = existingBookings.docs.any((doc) {
        final data = doc.data();
        final startTime = data['startTime']?.toDate();
        return startTime != null &&
            startTime.day == today.day &&
            startTime.month == today.month &&
            startTime.year == today.year;
      });

      if (hasActiveToday) {
        _showError('You already have an active booking today. You cannot book another slot.');
        setState(() => _isBooking = false);
        return;
      }
      
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      
      if (!userDoc.exists) {
        _showError('User data not found');
        setState(() => _isBooking = false);
        return;
      }
      
      final userData = userDoc.data() as Map<String, dynamic>;
      final userName = userData['name'] ?? 'User';
      final userSurname = userData['surname'] ?? '';
      final userEmail = user.email ?? '';
      final vehiclePlate = userData['vehiclePlate'] ?? '';
      
      // Check outstanding fine
      final outstandingFine = userData['outstandingFine'] ?? 0;
      if (outstandingFine > 0) {
        _showError('You have an outstanding fine of R$outstandingFine. Please pay at the gate before booking.');
        setState(() => _isBooking = false);
        return;
      }
      
      final now = DateTime.now();
      final startDateTime = DateTime(
        now.year, now.month, now.day,
        _startTime.hour, _startTime.minute,
      );
      final endDateTime = DateTime(
        now.year, now.month, now.day,
        _endTime.hour, _endTime.minute,
      );
      
      final slotNumber = widget.selectedSlot['slotNumber'].toString();
      
      String campusCode = '';
      if (widget.campus.displayName.contains('Steve Biko')) {
        campusCode = 'SB';
      } else if (widget.campus.displayName.contains('ML Sultan')) {
        campusCode = 'ML';
      } else if (widget.campus.displayName.contains('Ritson')) {
        campusCode = 'RC';
      } else if (widget.campus.displayName.contains('City')) {
        campusCode = 'CC';
      } else if (widget.campus.displayName.contains('Brickfield')) {
        campusCode = 'BF';
      }
      
      final slotId = _generateSlotId(slotNumber, widget.campus.displayName, campusCode);
      
      final pinCode = (100000 + DateTime.now().millisecondsSinceEpoch % 900000).toString();
      final bookingId = DateTime.now().millisecondsSinceEpoch.toString();
      
      final qrData = {
        'bookingId': bookingId,
        'slotId': slotId,
        'campus': widget.campus.displayName,
        'slotNumber': slotNumber,
        'userName': userName,
        'userSurname': userSurname,
        'userEmail': userEmail,
        'vehiclePlate': vehiclePlate,
        'pinCode': pinCode,
        'startTime': startDateTime.toIso8601String(),
        'endTime': endDateTime.toIso8601String(),
      };
      
      final qrCodeData = qrData.toString();
      
      await FirebaseFirestore.instance.collection('bookings').doc(bookingId).set({
        'bookingId': bookingId,
        'slotId': slotId,
        'slotNumber': slotNumber,
        'campus': widget.campus.displayName,
        'userId': user.uid,
        'userEmail': userEmail,
        'userName': userName,
        'userSurname': userSurname,
        'vehiclePlate': vehiclePlate,
        'pinCode': pinCode,
        'qrCodeData': qrCodeData,
        'bookingTime': FieldValue.serverTimestamp(),
        'status': 'active',
        'agreedToRules': _agreedToRules,
        'entryTime': null,
        'exitTime': null,
        'startTime': Timestamp.fromDate(startDateTime),
        'endTime': Timestamp.fromDate(endDateTime),
      });
      
      // Update slot status to booked (2)
      await FirebaseFirestore.instance
          .collection('parking_slots')
          .doc(slotId)
          .update({
            'status': '2', // 2 = booked/reserved
            'currentBookingId': bookingId,
          });
      
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => BookingConfirmationScreen(
              pinCode: pinCode,
              bookingId: bookingId,
              qrCodeData: qrCodeData,
              campus: widget.campus.displayName,
              slotNumber: slotNumber,
              startTime: startDateTime,
              endTime: endDateTime,
              userName: userName,
              userSurname: userSurname,
              userEmail: userEmail,
              vehiclePlate: vehiclePlate,
            ),
          ),
        );
      }
      
    } catch (e) {
      print('Booking error: $e');
      _showError('Booking failed: ${e.toString()}');
      setState(() => _isBooking = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    final formatter = DateFormat('h:mm a');
    final startFormatted = formatter.format(DateTime(
      2024, 1, 1,
      _startTime.hour, _startTime.minute,
    ));
    final endFormatted = formatter.format(DateTime(
      2024, 1, 1,
      _endTime.hour, _endTime.minute,
    ));
    
    final duration = _endTime.hour - _startTime.hour;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Parking Time'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Text('Selected Slot', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 8),
                    Text(
                      'Slot ${widget.selectedSlot['slotNumber']}',
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      widget.campus.displayName,
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const Icon(Icons.access_time, size: 48, color: Colors.blue),
                    const SizedBox(height: 16),
                    const Text('Select Parking Duration', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 24),
                    
                    ListTile(
                      title: const Text('Start Time'),
                      subtitle: Text(startFormatted, style: const TextStyle(fontSize: 18)),
                      trailing: const Icon(Icons.arrow_forward_ios),
                      onTap: _selectStartTime,
                      tileColor: Colors.blue.shade50,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    const SizedBox(height: 12),
                    
                    ListTile(
                      title: const Text('End Time'),
                      subtitle: Text(endFormatted, style: const TextStyle(fontSize: 18)),
                      trailing: const Icon(Icons.arrow_forward_ios),
                      onTap: _selectEndTime,
                      tileColor: Colors.red.shade50,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    const SizedBox(height: 16),
                    
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.timer, size: 20),
                          const SizedBox(width: 8),
                          Text('Duration: $duration hours', style: const TextStyle(fontSize: 16)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 20),
            
            // Rules Agreement
            Card(
              color: Colors.orange.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Checkbox(
                          value: _agreedToRules,
                          onChanged: (value) => setState(() => _agreedToRules = value ?? false),
                        ),
                        Expanded(
                          child: GestureDetector(
                            onTap: _showRulesDialog,
                            child: const Text(
                              'I agree to the parking rules and penalties',
                              style: TextStyle(decoration: TextDecoration.underline),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: _showRulesDialog,
                      child: const Text(
                        'View Full Rules & Penalties',
                        style: TextStyle(fontSize: 12, color: Colors.blue),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 20),
            
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(12)),
              child: Row(
                children: [
                  const Icon(Icons.local_parking, color: Colors.green),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Slot ${widget.selectedSlot['slotNumber']} is available',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 24),
            
            SizedBox(
              width: double.infinity,
              height: 54,
              child: _isBooking
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton(
                      onPressed: _confirmBooking,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _agreedToRules ? Colors.green : Colors.grey,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Confirm Booking', style: TextStyle(fontSize: 18)),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============ BOOKING CONFIRMATION SCREEN ============

// ============ BOOKING CONFIRMATION SCREEN (UPDATED) ============

class BookingConfirmationScreen extends StatelessWidget {
  final String pinCode;
  final String bookingId;
  final String qrCodeData;
  final String campus;
  final String slotNumber;
  final DateTime startTime;
  final DateTime endTime;
  final String userName;
  final String userSurname;
  final String userEmail;
  final String vehiclePlate;

  const BookingConfirmationScreen({
    super.key,
    required this.pinCode,
    required this.bookingId,
    required this.qrCodeData,
    required this.campus,
    required this.slotNumber,
    required this.startTime,
    required this.endTime,
    required this.userName,
    required this.userSurname,
    required this.userEmail,
    required this.vehiclePlate,
  });

  String _formatTime(DateTime time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  void _goToDashboard(BuildContext context) {
    // Navigate back to the main app screen (campus selection with sidebar)
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const MainAppScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Booking Confirmed!'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.check_circle, size: 80, color: Colors.green),
            const SizedBox(height: 16),
            const Text(
              'Booking Successful!',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Booking ID: ${bookingId.substring(0, 8)}',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            
            // QR Code
            Center(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.blue, width: 2),
                ),
                child: QrImageView(
                  data: qrCodeData,
                  version: QrVersions.auto,
                  size: 200,
                ),
              ),
            ),
            const SizedBox(height: 16),
            
            // PIN Code Display
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.blue),
              ),
              child: Column(
                children: [
                  const Text('Your Gate Access PIN', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(
                    pinCode,
                    style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, letterSpacing: 8, fontFamily: 'monospace'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            
            // Booking Details
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Booking Details', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const Divider(),
                    Text('Name: $userName $userSurname'),
                    Text('Email: $userEmail'),
                    Text('Vehicle: $vehiclePlate'),
                    Text('Campus: $campus'),
                    Text('Slot: $slotNumber'),
                    Text('Time: ${_formatTime(startTime)} - ${_formatTime(endTime)}'),
                    Text('PIN: $pinCode', style: const TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            
            // Important Info
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info, color: Colors.orange),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Important: You have 15 minutes to arrive after your start time. Late arrival will result in a R200 no-show fee.',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            
            // Two buttons: Share QR and Go to Dashboard
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      // Share QR code functionality
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Share feature coming soon'), backgroundColor: Colors.blue),
                      );
                    },
                    icon: const Icon(Icons.share),
                    label: const Text('Share'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _goToDashboard(context),
                    icon: const Icon(Icons.dashboard),
                    label: const Text('Go to Dashboard'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}