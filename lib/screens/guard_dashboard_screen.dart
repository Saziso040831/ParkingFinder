import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/firestore_service.dart';
import '../models/booking.dart';
import '../models/slot.dart';

class GuardDashboardScreen extends StatefulWidget {
  const GuardDashboardScreen({super.key});

  @override
  State<GuardDashboardScreen> createState() => _GuardDashboardScreenState();
}

class _GuardDashboardScreenState extends State<GuardDashboardScreen> {
  final FirestoreService _firestore = FirestoreService();
  int _selectedIndex = 0;

  final List<Widget> _pages = [
    const ActiveBookingsScreen(),
    const VerifyPINScreen(),
    const EntryHistoryScreen(),
    const SlotStatusScreen(),
  ];

  final List<String> _titles = [
    'Active Bookings',
    'Verify PIN',
    'Entry History',
    'Slot Status',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_selectedIndex]),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => FirebaseAuth.instance.signOut(),
          ),
        ],
      ),
      body: _pages[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.blue,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.book_online),
            label: 'Bookings',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.qr_code_scanner),
            label: 'Verify',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.history),
            label: 'History',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.local_parking),
            label: 'Slots',
          ),
        ],
      ),
    );
  }
}

// ============ ACTIVE BOOKINGS SCREEN ============

class ActiveBookingsScreen extends StatelessWidget {
  const ActiveBookingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('bookings')
          .where('status', isEqualTo: BookingStatus.active.index)
          .orderBy('bookingTime', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        
        final bookings = snapshot.data?.docs ?? [];
        
        if (bookings.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.book_online, size: 64, color: Colors.grey),
                SizedBox(height: 16),
                Text(
                  'No active bookings',
                  style: TextStyle(fontSize: 18, color: Colors.grey),
                ),
                SizedBox(height: 8),
                Text(
                  'Waiting for users to book slots',
                  style: TextStyle(fontSize: 14, color: Colors.grey),
                ),
              ],
            ),
          );
        }
        
        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: bookings.length,
          itemBuilder: (context, index) {
            final doc = bookings[index];
            final data = doc.data() as Map<String, dynamic>;
            final booking = Booking.fromMap(data, doc.id);
            
            return Card(
              elevation: 3,
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.blue.shade50,
                      Colors.white,
                    ],
                  ),
                ),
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
                              color: Colors.green,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'ACTIVE',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            _formatTime(booking.bookingTime),
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Icon(Icons.person, size: 20, color: Colors.blue),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              booking.userName,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.email, size: 16, color: Colors.grey),
                          const SizedBox(width: 8),
                          Text(
                            booking.userEmail,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.local_parking, size: 16, color: Colors.grey),
                          const SizedBox(width: 8),
                          Text('${booking.campus} - Lot ${booking.lotNumber} - Slot ${booking.slotNumber}'),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.pin, size: 16, color: Colors.orange),
                          const SizedBox(width: 8),
                          Text(
                            'PIN: ${booking.pinCode}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.timer, size: 16, color: Colors.orange),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Valid until: ${_formatDateTime(booking.validUntil)}',
                                style: const TextStyle(fontSize: 12),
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
          },
        );
      },
    );
  }
}

// ============ VERIFY PIN SCREEN ============

class VerifyPINScreen extends StatefulWidget {
  const VerifyPINScreen({super.key});

  @override
  State<VerifyPINScreen> createState() => _VerifyPINScreenState();
}

class _VerifyPINScreenState extends State<VerifyPINScreen> {
  final TextEditingController _pinController = TextEditingController();
  final FirestoreService _firestore = FirestoreService();
  String _message = '';
  Color _messageColor = Colors.black;
  bool _isVerifying = false;
  Booking? _verifiedBooking;

  Future<void> _verifyPin() async {
    final pin = _pinController.text.trim();
    
    if (pin.isEmpty) {
      setState(() {
        _message = 'Please enter a PIN';
        _messageColor = Colors.red;
        _verifiedBooking = null;
      });
      return;
    }
    
    if (pin.length != 6) {
      setState(() {
        _message = 'PIN must be 6 digits';
        _messageColor = Colors.red;
        _verifiedBooking = null;
      });
      return;
    }

    setState(() {
      _isVerifying = true;
      _message = 'Verifying...';
      _messageColor = Colors.blue;
    });

    try {
      final booking = await _firestore.verifyBookingPIN(pin);
      
      if (booking == null) {
        setState(() {
          _message = '❌ Invalid or expired PIN';
          _messageColor = Colors.red;
          _isVerifying = false;
          _verifiedBooking = null;
        });
      } else {
        setState(() {
          _verifiedBooking = booking;
          _message = '✅ VALID! ${booking.userName}';
          _messageColor = Colors.green;
          _isVerifying = false;
        });
      }
    } catch (e) {
      setState(() {
        _message = 'Error: ${e.toString()}';
        _messageColor = Colors.red;
        _isVerifying = false;
        _verifiedBooking = null;
      });
    }
  }

  Future<void> _allowEntry() async {
    if (_verifiedBooking == null) return;
    
    setState(() {
      _isVerifying = true;
      _message = 'Processing entry...';
    });
    
    await _firestore.markBookingAsUsed(_verifiedBooking!.bookingId);
    
    setState(() {
      _message = '✅ Entry allowed! Gate opened.';
      _messageColor = Colors.green;
      _isVerifying = false;
      _pinController.clear();
      _verifiedBooking = null;
    });
    
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() {
          _message = '';
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 20),
          
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.blue.shade100,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.qr_code_scanner, size: 60, color: Colors.blue),
          ),
          
          const SizedBox(height: 24),
          
          const Text(
            'Scan or Enter PIN',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          
          const SizedBox(height: 8),
          
          Text(
            'Enter the 6-digit PIN from the user',
            style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            textAlign: TextAlign.center,
          ),
          
          const SizedBox(height: 32),
          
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
          
          const SizedBox(height: 20),
          
          ElevatedButton(
            onPressed: _isVerifying ? null : _verifyPin,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: _isVerifying
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Verify PIN', style: TextStyle(fontSize: 16)),
          ),
          
          const SizedBox(height: 20),
          
          if (_message.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _messageColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _messageColor, width: 1),
              ),
              child: Column(
                children: [
                  Icon(
                    _message.contains('✅') ? Icons.check_circle : Icons.cancel,
                    color: _messageColor,
                    size: 32,
                  ),
                  const SizedBox(height: 8),
                  Text(_message, style: TextStyle(color: _messageColor)),
                ],
              ),
            ),
          
          if (_verifiedBooking != null) ...[
            const SizedBox(height: 20),
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Booking Details',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Divider(),
                    _buildDetailRow('Name', _verifiedBooking!.userName),
                    _buildDetailRow('Email', _verifiedBooking!.userEmail),
                    _buildDetailRow('Campus', _verifiedBooking!.campus),
                    _buildDetailRow('Parking Lot', _verifiedBooking!.lotNumber),
                    _buildDetailRow('Slot Number', _verifiedBooking!.slotNumber),
                    _buildDetailRow('Booking Time', _formatDateTime(_verifiedBooking!.bookingTime)),
                    _buildDetailRow('Valid Until', _formatDateTime(_verifiedBooking!.validUntil)),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _allowEntry,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.park),
                          SizedBox(width: 8),
                          Text('Allow Entry & Open Gate'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
          ),
          const SizedBox(width: 8),
          const Text(':'),
          const SizedBox(width: 8),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}

// ============ ENTRY HISTORY SCREEN ============

class EntryHistoryScreen extends StatelessWidget {
  const EntryHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('bookings')
          .where('status', whereIn: [BookingStatus.verified.index, BookingStatus.completed.index])
          .orderBy('bookingTime', descending: true)
          .limit(50)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        
        final bookings = snapshot.data?.docs ?? [];
        
        if (bookings.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.history, size: 64, color: Colors.grey),
                SizedBox(height: 16),
                Text('No entry history', style: TextStyle(fontSize: 18, color: Colors.grey)),
              ],
            ),
          );
        }
        
        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: bookings.length,
          itemBuilder: (context, index) {
            final doc = bookings[index];
            final data = doc.data() as Map<String, dynamic>;
            final booking = Booking.fromMap(data, doc.id);
            
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: booking.status == BookingStatus.completed ? Colors.green : Colors.blue,
                  child: Icon(
                    booking.status == BookingStatus.completed ? Icons.done_all : Icons.check,
                    color: Colors.white,
                    size: 16,
                  ),
                ),
                title: Text(booking.userName),
                subtitle: Text('${booking.campus} - Slot ${booking.slotNumber}'),
                trailing: Text(
                  _formatTime(booking.bookingTime),
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

// ============ SLOT STATUS SCREEN ============

class SlotStatusScreen extends StatelessWidget {
  const SlotStatusScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final firestore = FirestoreService();
    
    return StreamBuilder<List<ParkingSlot>>(
      stream: firestore.getAllSlots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        
        final slots = snapshot.data ?? [];
        final available = slots.where((s) => s.status == SlotStatus.available).length;
        final taken = slots.where((s) => s.status == SlotStatus.taken).length;
        final reserved = slots.where((s) => s.status == SlotStatus.reserved).length;
        
        return Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: _buildStatCard('Available', available.toString(), Colors.green),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildStatCard('Taken', taken.toString(), Colors.red),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildStatCard('Reserved', reserved.toString(), Colors.blue),
                  ),
                ],
              ),
            ),
            
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: slots.length,
                itemBuilder: (context, index) {
                  final slot = slots[index];
                  return Card(
                    child: ListTile(
                      leading: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: _getStatusColor(slot.status),
                          shape: BoxShape.circle,
                        ),
                      ),
                      title: Text(slot.id),
                      subtitle: Text('${slot.campus} - Lot ${slot.lotNumber}'),
                      trailing: Text(
                        slot.statusText,
                        style: TextStyle(
                          color: _getStatusColor(slot.status),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatCard(String title, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color, width: 1),
      ),
      child: Column(
        children: [
          Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color)),
          Text(title, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }

  Color _getStatusColor(SlotStatus status) {
    switch (status) {
      case SlotStatus.available:
        return Colors.green;
      case SlotStatus.taken:
        return Colors.red;
      case SlotStatus.reserved:
        return Colors.blue;
      case SlotStatus.disabled:
        return Colors.grey;
      case SlotStatus.guest:
        return Colors.orange;
    }
  }
}

// ============ HELPER FUNCTIONS ============

String _formatTime(DateTime time) {
  return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
}

String _formatDateTime(DateTime time) {
  return '${time.day}/${time.month}/${time.year} ${_formatTime(time)}';
}