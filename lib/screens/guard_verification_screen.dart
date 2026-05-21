import 'package:flutter/material.dart';
import '../services/firestore_service.dart';
import '../models/booking.dart';

class GuardVerificationScreen extends StatefulWidget {
  const GuardVerificationScreen({super.key});

  @override
  State<GuardVerificationScreen> createState() => _GuardVerificationScreenState();
}

class _GuardVerificationScreenState extends State<GuardVerificationScreen> {
  final TextEditingController _pinController = TextEditingController();
  final FirestoreService _firestore = FirestoreService();
  String _message = '';
  bool _isVerifying = false;
  Color _messageColor = Colors.black;

  Future<void> _verifyPin() async {
    final String pin = _pinController.text.trim();
    
    if (pin.isEmpty) {
      setState(() {
        _message = 'Please enter a PIN';
        _messageColor = Colors.red;
      });
      return;
    }
    
    if (pin.length != 6) {
      setState(() {
        _message = 'PIN must be 6 digits';
        _messageColor = Colors.red;
      });
      return;
    }

    setState(() {
      _isVerifying = true;
      _message = 'Verifying...';
      _messageColor = Colors.blue;
    });

    try {
      // Verify the PIN
      final Booking? booking = await _firestore.verifyBookingPIN(pin);
      
      if (booking == null) {
        setState(() {
          _message = '❌ Invalid or expired PIN';
          _messageColor = Colors.red;
          _isVerifying = false;
        });
      } else {
        // Mark as used after successful verification
        await _firestore.markBookingAsUsed(booking.bookingId);
        
        setState(() {
          _message = '✅ VALID! ${booking.userName}\n📍 ${booking.campus} - Lot ${booking.lotNumber} - Slot ${booking.slotNumber}';
          _messageColor = Colors.green;
          _isVerifying = false;
        });
        
        // Clear the input
        _pinController.clear();
      }
    } catch (e) {
      setState(() {
        _message = 'Error: ${e.toString()}';
        _messageColor = Colors.red;
        _isVerifying = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gate Guard - PIN Verification'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        centerTitle: true,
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
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 20),
                
                // Icon
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade100,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.security,
                    size: 60,
                    color: Colors.blue,
                  ),
                ),
                
                const SizedBox(height: 24),
                
                const Text(
                  'Enter 6-digit PIN from user',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                
                const SizedBox(height: 8),
                
                Text(
                  'Ask the user for their gate access PIN',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                  textAlign: TextAlign.center,
                ),
                
                const SizedBox(height: 32),
                
                // PIN Input Field
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withOpacity(0.2),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: TextField(
                    controller: _pinController,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    maxLength: 6,
                    decoration: InputDecoration(
                      hintText: 'Enter 6-digit PIN',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      counterText: '',
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 20,
                      ),
                    ),
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 8,
                      fontFamily: 'monospace',
                    ),
                    onSubmitted: (_) => _verifyPin(),
                  ),
                ),
                
                const SizedBox(height: 24),
                
                // Verify Button
                ElevatedButton(
                  onPressed: _isVerifying ? null : _verifyPin,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    minimumSize: const Size(double.infinity, 54),
                  ),
                  child: _isVerifying
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Verify PIN',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
                
                const SizedBox(height: 24),
                
                // Message Display
                if (_message.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: _messageColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _messageColor,
                        width: 1,
                      ),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          _message.contains('✅') 
                              ? Icons.check_circle 
                              : _message.contains('❌') 
                                  ? Icons.cancel 
                                  : Icons.info,
                          color: _messageColor,
                          size: 32,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _message,
                          style: TextStyle(
                            color: _messageColor,
                            fontWeight: FontWeight.w500,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                
                const Spacer(),
                
                // Instructions Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.info, color: Colors.orange),
                          SizedBox(width: 8),
                          Text(
                            'Instructions',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.orange,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _buildInstruction(
                        '1. Ask user for their 6-digit gate access PIN',
                      ),
                      _buildInstruction(
                        '2. Enter the PIN in the field above',
                      ),
                      _buildInstruction(
                        '3. If valid, open the gate',
                      ),
                      _buildInstruction(
                        '4. Direct user to their assigned parking lot:',
                      ),
                      if (_message.contains('VALID') && _message.contains('📍'))
                        Padding(
                          padding: const EdgeInsets.only(left: 20, top: 8),
                          child: Text(
                            _message.split('📍').last.trim(),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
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

  Widget _buildInstruction(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(fontSize: 12),
      ),
    );
  }
}