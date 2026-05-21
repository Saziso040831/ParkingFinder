import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

class BookingConfirmationScreen extends StatelessWidget {
  final String pinCode;
  final String bookingId;
  final String campus;
  final String slotNumber;
  final DateTime startTime;
  final DateTime endTime;
  final String userName;
  final String userSurname;
  final String userEmail;

  const BookingConfirmationScreen({
    super.key,
    required this.pinCode,
    required this.bookingId,
    required this.campus,
    required this.slotNumber,
    required this.startTime,
    required this.endTime,
    required this.userName,
    required this.userSurname,
    required this.userEmail,
  });

  String _formatTime(DateTime time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final qrData = {
      'bookingId': bookingId,
      'campus': campus,
      'slotNumber': slotNumber,
      'userName': userName,
      'pinCode': pinCode,
    };
    final qrCodeData = qrData.toString();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Booking Confirmed!'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            // Go back to previous screen (ParkingSlotsScreen)
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
              Navigator.pushReplacementNamed(context, '/user');
            }
          },
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.check_circle, size: 80, color: Colors.green),
            const SizedBox(height: 16),
            const Text('Booking Successful!', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text('Booking ID: ${bookingId.substring(0, 8)}', style: const TextStyle(fontSize: 12, color: Colors.grey), textAlign: TextAlign.center),
            const SizedBox(height: 24),
            
            Center(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.blue, width: 2),
                ),
                child: QrImageView(data: qrCodeData, version: QrVersions.auto, size: 200),
              ),
            ),
            const SizedBox(height: 16),
            
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.blue)),
              child: Column(
                children: [
                  const Text('Your Gate Access PIN', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(pinCode, style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, letterSpacing: 8, fontFamily: 'monospace')),
                ],
              ),
            ),
            const SizedBox(height: 16),
            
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
                    Text('Campus: $campus'),
                    Text('Slot: $slotNumber'),
                    Text('Time: ${_formatTime(startTime)} - ${_formatTime(endTime)}'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: BorderRadius.circular(8)),
              child: const Row(
                children: [
                  Icon(Icons.info, color: Colors.orange, size: 16),
                  SizedBox(width: 8),
                  Expanded(child: Text('Show this QR code or PIN to the guard at the gate.', style: TextStyle(fontSize: 12))),
                ],
              ),
            ),
            const SizedBox(height: 16),
            
            ElevatedButton(
              onPressed: () {
                // Go back to previous screen
                if (Navigator.canPop(context)) {
                  Navigator.pop(context);
                } else {
                  Navigator.pushReplacementNamed(context, '/user');
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green, padding: const EdgeInsets.symmetric(vertical: 14)),
              child: const Text('Back'),
            ),
          ],
        ),
      ),
    );
  }
}