import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AdminQRScannerScreen extends StatefulWidget {
  const AdminQRScannerScreen({super.key});

  @override
  State<AdminQRScannerScreen> createState() => _AdminQRScannerScreenState();
}

class _AdminQRScannerScreenState extends State<AdminQRScannerScreen> {
  MobileScannerController cameraController = MobileScannerController();
  String _scanResult = '';
  bool _isProcessing = false;
  Map<String, dynamic>? _verifiedBooking;
  final TextEditingController _pinController = TextEditingController();

  List<Map<String, dynamic>> _cachedVipMembers = [];
  DateTime _lastVipCacheUpdate = DateTime.now().subtract(const Duration(hours: 1));

  @override
  void dispose() {
    cameraController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _refreshVipCache() async {
    if (DateTime.now().difference(_lastVipCacheUpdate).inMinutes < 5) {
      return;
    }
    
    try {
      final querySnapshot = await FirebaseFirestore.instance
          .collection('vip_members')
          .where('isActive', isEqualTo: true)
          .get();
      
      _cachedVipMembers = [];
      for (var doc in querySnapshot.docs) {
        final data = doc.data();
        _cachedVipMembers.add({
          'id': doc.id,
          'pinCode': data['pinCode']?.toString() ?? '',
          'name': data['name']?.toString() ?? '',
          'surname': data['surname']?.toString() ?? '',
          'email': data['email']?.toString() ?? '',
          'vehiclePlate': data['vehiclePlate']?.toString() ?? '',
          'campus': data['campus']?.toString() ?? '',
          'slotNumber': data['slotNumber']?.toString() ?? '',
          'slotId': data['slotId']?.toString() ?? '',
          'type': data['type'] ?? 0,
          'isActive': data['isActive'] == true,
        });
      }
      _lastVipCacheUpdate = DateTime.now();
    } catch (e) {
      print('Error refreshing VIP cache: $e');
    }
  }

  Future<Map<String, dynamic>?> _checkVIPMember(String input) async {
    await _refreshVipCache();
    
    for (var vip in _cachedVipMembers) {
      if (vip['pinCode'] == input && vip['isActive'] == true) {
        return {
          'isVIP': true,
          'memberId': vip['id'],
          'name': vip['name'],
          'surname': vip['surname'],
          'email': vip['email'],
          'vehiclePlate': vip['vehiclePlate'],
          'campus': vip['campus'],
          'slotNumber': vip['slotNumber'],
          'slotId': vip['slotId'],
          'type': vip['type'],
          'pinCode': vip['pinCode'],
        };
      }
    }
    
    if (input.contains('memberId')) {
      try {
        final cleanInput = input.replaceAll('{', '').replaceAll('}', '');
        final parts = cleanInput.split(', ');
        for (var part in parts) {
          if (part.contains('memberId')) {
            final memberId = part.split(': ')[1].replaceAll('"', '');
            final memberDoc = await FirebaseFirestore.instance
                .collection('vip_members')
                .doc(memberId)
                .get();
            
            if (memberDoc.exists) {
              final data = memberDoc.data() as Map<String, dynamic>;
              if (data['isActive'] == true) {
                return {
                  'isVIP': true,
                  'memberId': memberId,
                  'name': data['name']?.toString() ?? '',
                  'surname': data['surname']?.toString() ?? '',
                  'email': data['email']?.toString() ?? '',
                  'vehiclePlate': data['vehiclePlate']?.toString() ?? '',
                  'campus': data['campus']?.toString() ?? '',
                  'slotNumber': data['slotNumber']?.toString() ?? '',
                  'slotId': data['slotId']?.toString() ?? '',
                  'type': data['type'] ?? 0,
                  'pinCode': data['pinCode']?.toString() ?? '',
                };
              }
            }
          }
        }
      } catch (e) {
        print('Error parsing VIP QR: $e');
      }
    }
    
    return null;
  }

  Future<Map<String, dynamic>> _getUserWithFine(String userId) async {
    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .get();
    
    if (userDoc.exists) {
      final userData = userDoc.data() as Map<String, dynamic>;
      return {
        'outstandingFine': userData['outstandingFine'] ?? 0,
        'vehiclePlate': userData['vehiclePlate'] ?? '',
        'name': userData['name'] ?? '',
        'surname': userData['surname'] ?? '',
      };
    }
    return {'outstandingFine': 0, 'vehiclePlate': '', 'name': '', 'surname': ''};
  }

  Future<void> _verifyAndProcess(String qrData) async {
    setState(() {
      _scanResult = 'Verifying...';
    });

    try {
      final vipMember = await _checkVIPMember(qrData);
      
      if (vipMember != null) {
        final slotId = vipMember['slotId'];
        final today = DateTime.now();
        final startOfDay = DateTime(today.year, today.month, today.day);
        
        final existingSession = await FirebaseFirestore.instance
            .collection('sessions')
            .where('vipMemberId', isEqualTo: vipMember['memberId'])
            .where('status', isEqualTo: 'active')
            .where('startTime', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
            .get();
        
        final hasActiveSession = existingSession.docs.isNotEmpty;
        
        setState(() {
          _verifiedBooking = {
            'isVIP': true,
            'id': vipMember['memberId'],
            'userName': vipMember['name'],
            'userSurname': vipMember['surname'],
            'userEmail': vipMember['email'],
            'slotNumber': vipMember['slotNumber'],
            'campus': vipMember['campus'],
            'slotId': slotId,
            'pinCode': vipMember['pinCode'],
            'hasActiveSession': hasActiveSession,
            'vehiclePlate': vipMember['vehiclePlate'],
            'status': hasActiveSession ? 'session_started' : 'active',
          };
          if (hasActiveSession && existingSession.docs.isNotEmpty) {
            _verifiedBooking!['sessionId'] = existingSession.docs.first.id;
          }
          _isProcessing = false;
        });
        
        if (hasActiveSession) {
          setState(() {
            _scanResult = '✅ VIP Member - Ready to EXIT';
          });
        } else {
          setState(() {
            _scanResult = '✅ VIP Member - Ready to ENTER';
          });
        }
        return;
      }
      
      String bookingId = qrData;
      if (qrData.contains('bookingId')) {
        final parts = qrData.replaceAll('{', '').replaceAll('}', '').split(', ');
        for (var part in parts) {
          if (part.contains('bookingId')) {
            bookingId = part.split(': ')[1].replaceAll('"', '');
            break;
          }
        }
      }
      
      final doc = await FirebaseFirestore.instance
          .collection('bookings')
          .doc(bookingId)
          .get();
      
      if (!doc.exists) {
        setState(() {
          _scanResult = '❌ Booking not found';
          _verifiedBooking = null;
          _isProcessing = false;
        });
        return;
      }
      
      final data = doc.data() as Map<String, dynamic>;
      
      if (data['status'] == 'completed') {
        setState(() {
          _scanResult = '❌ This booking has already been completed';
          _verifiedBooking = null;
          _isProcessing = false;
        });
        return;
      }
      
      final userInfo = await _getUserWithFine(data['userId']);
      final hasOutstandingFine = (userInfo['outstandingFine'] ?? 0) > 0;
      
      // IMPORTANT FIX: Check for active sessions using both bookingId and userId
      final sessionQuery = await FirebaseFirestore.instance
          .collection('sessions')
          .where('bookingId', isEqualTo: bookingId)
          .where('status', isEqualTo: 'active')
          .get();
      
      // Also check by userId for any active sessions
      final userSessionQuery = await FirebaseFirestore.instance
          .collection('sessions')
          .where('userId', isEqualTo: data['userId'])
          .where('status', isEqualTo: 'active')
          .get();
      
      final endedSessionQuery = await FirebaseFirestore.instance
          .collection('sessions')
          .where('bookingId', isEqualTo: bookingId)
          .where('status', isEqualTo: 'ended')
          .get();
      
      bool hasActiveSession = sessionQuery.docs.isNotEmpty || userSessionQuery.docs.isNotEmpty;
      bool hasEndedSession = endedSessionQuery.docs.isNotEmpty;
      
      if (hasEndedSession && !hasActiveSession) {
        setState(() {
          _scanResult = '❌ This session has already been completed';
          _verifiedBooking = null;
          _isProcessing = false;
        });
        return;
      }
      
      setState(() {
        _verifiedBooking = data;
        _verifiedBooking!['id'] = doc.id;
        _verifiedBooking!['hasActiveSession'] = hasActiveSession;
        _verifiedBooking!['outstandingFine'] = userInfo['outstandingFine'] ?? 0;
        _verifiedBooking!['vehiclePlate'] = userInfo['vehiclePlate'] ?? '';
        _verifiedBooking!['isVIP'] = false;
        if (hasActiveSession) {
          if (sessionQuery.docs.isNotEmpty) {
            _verifiedBooking!['sessionId'] = sessionQuery.docs.first.id;
          } else if (userSessionQuery.docs.isNotEmpty) {
            _verifiedBooking!['sessionId'] = userSessionQuery.docs.first.id;
          }
        }
        _isProcessing = false;
      });
      
      if (hasActiveSession) {
        setState(() {
          _scanResult = '✅ Session Active - Ready to EXIT';
        });
      } else if (hasOutstandingFine) {
        setState(() {
          _scanResult = '⚠️ User has outstanding fine - Collect payment first';
        });
      } else {
        setState(() {
          _scanResult = '✅ Booking Verified - Ready to ENTER';
        });
      }
      
    } catch (e) {
      print('Error: $e');
      setState(() {
        _scanResult = '❌ Error verifying: $e';
        _verifiedBooking = null;
        _isProcessing = false;
      });
    }
  }

  Future<void> _verifyByPIN() async {
    final String pin = _pinController.text.trim();
    if (pin.isEmpty || pin.length != 6) {
      _showError('Please enter a valid 6-digit PIN');
      return;
    }
    
    setState(() {
      _scanResult = 'Verifying PIN...';
      _isProcessing = true;
    });
    
    try {
      final FirebaseFirestore firestore = FirebaseFirestore.instance;
      
      final vipQuery = await firestore
          .collection('vip_members')
          .where('pinCode', isEqualTo: pin)
          .where('isActive', isEqualTo: true)
          .limit(1)
          .get();
      
      if (vipQuery.docs.isNotEmpty) {
        final vipDoc = vipQuery.docs.first;
        final vipData = vipDoc.data();
        
        final String memberId = vipDoc.id;
        final String slotId = vipData['slotId']?.toString() ?? '';
        final String slotNumber = vipData['slotNumber']?.toString() ?? 'N/A';
        final String campus = vipData['campus']?.toString() ?? 'N/A';
        final String name = vipData['name']?.toString() ?? '';
        final String surname = vipData['surname']?.toString() ?? '';
        final String email = vipData['email']?.toString() ?? '';
        final String vehiclePlate = vipData['vehiclePlate']?.toString() ?? '';
        
        final today = DateTime.now();
        final startOfDay = DateTime(today.year, today.month, today.day);
        
        final existingSession = await firestore
            .collection('sessions')
            .where('vipMemberId', isEqualTo: memberId)
            .where('status', isEqualTo: 'active')
            .where('startTime', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
            .get();
        
        final bool hasActiveSession = existingSession.docs.isNotEmpty;
        String? existingSessionId;
        if (hasActiveSession && existingSession.docs.isNotEmpty) {
          existingSessionId = existingSession.docs.first.id;
        }
        
        setState(() {
          _verifiedBooking = {
            'isVIP': true,
            'id': memberId,
            'userName': name,
            'userSurname': surname,
            'userEmail': email,
            'slotNumber': slotNumber,
            'campus': campus,
            'slotId': slotId,
            'pinCode': pin,
            'hasActiveSession': hasActiveSession,
            'vehiclePlate': vehiclePlate,
            'status': hasActiveSession ? 'session_started' : 'active',
          };
          if (existingSessionId != null) {
            _verifiedBooking!['sessionId'] = existingSessionId;
          }
          _isProcessing = false;
          _pinController.clear();
        });
        
        if (hasActiveSession) {
          setState(() {
            _scanResult = '✅ VIP Member - Ready to EXIT';
          });
        } else {
          setState(() {
            _scanResult = '✅ VIP Member - Ready to ENTER';
          });
        }
        return;
      }
      
      // IMPORTANT FIX: Check both active bookings AND active sessions by PIN
      // First, find the booking by PIN
      final bookingsQuery = await firestore
          .collection('bookings')
          .where('pinCode', isEqualTo: pin)
          .limit(1)
          .get();
      
      if (bookingsQuery.docs.isEmpty) {
        setState(() {
          _scanResult = '❌ Invalid PIN';
          _verifiedBooking = null;
          _isProcessing = false;
        });
        return;
      }
      
      final doc = bookingsQuery.docs.first;
      final Map<String, dynamic> data = doc.data();
      final String bookingId = doc.id;
      final String userId = data['userId'] ?? '';
      
      // Check for active session using both bookingId and userId
      final sessionByBookingId = await firestore
          .collection('sessions')
          .where('bookingId', isEqualTo: bookingId)
          .where('status', isEqualTo: 'active')
          .get();
      
      final sessionByUserId = await firestore
          .collection('sessions')
          .where('userId', isEqualTo: userId)
          .where('status', isEqualTo: 'active')
          .get();
      
      final endedSessionQuery = await firestore
          .collection('sessions')
          .where('bookingId', isEqualTo: bookingId)
          .where('status', isEqualTo: 'ended')
          .get();
      
      bool hasActiveSession = sessionByBookingId.docs.isNotEmpty || sessionByUserId.docs.isNotEmpty;
      bool hasEndedSession = endedSessionQuery.docs.isNotEmpty;
      
      if (hasEndedSession && !hasActiveSession) {
        setState(() {
          _scanResult = '❌ This session has already been completed';
          _verifiedBooking = null;
          _isProcessing = false;
        });
        return;
      }
      
      final userInfo = await _getUserWithFine(userId);
      final int outstandingFine = (userInfo['outstandingFine'] ?? 0) as int;
      final bool hasOutstandingFine = outstandingFine > 0;
      
      setState(() {
        _verifiedBooking = data;
        _verifiedBooking!['id'] = bookingId;
        _verifiedBooking!['hasActiveSession'] = hasActiveSession;
        _verifiedBooking!['outstandingFine'] = outstandingFine;
        _verifiedBooking!['vehiclePlate'] = userInfo['vehiclePlate'] ?? '';
        _verifiedBooking!['isVIP'] = false;
        if (hasActiveSession) {
          if (sessionByBookingId.docs.isNotEmpty) {
            _verifiedBooking!['sessionId'] = sessionByBookingId.docs.first.id;
          } else if (sessionByUserId.docs.isNotEmpty) {
            _verifiedBooking!['sessionId'] = sessionByUserId.docs.first.id;
          }
        }
        _isProcessing = false;
        _pinController.clear();
      });
      
      if (hasActiveSession) {
        setState(() {
          _scanResult = '✅ Session Active - Ready to EXIT';
        });
      } else if (hasOutstandingFine) {
        setState(() {
          _scanResult = '⚠️ User has outstanding fine: R$outstandingFine - Collect payment first';
        });
      } else {
        setState(() {
          _scanResult = '✅ Booking Verified - Ready to ENTER';
        });
      }
      
    } catch (e) {
      print('Error verifying PIN: $e');
      setState(() {
        _scanResult = '❌ Error verifying PIN: $e';
        _verifiedBooking = null;
        _isProcessing = false;
      });
    }
  }

  Future<void> _collectPayment() async {
    if (_verifiedBooking == null) return;
    
    final userId = _verifiedBooking!['userId'];
    final outstandingFine = _verifiedBooking!['outstandingFine'] ?? 0;
    
    if (outstandingFine <= 0) return;
    
    setState(() => _isProcessing = true);
    
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .update({
            'outstandingFine': 0,
          });
      
      _showSuccess('Payment of R$outstandingFine collected. User can now proceed.');
      
      setState(() {
        _verifiedBooking!['outstandingFine'] = 0;
        _scanResult = '✅ Payment collected - Ready to ENTER';
        _isProcessing = false;
      });
      
    } catch (e) {
      _showError('Failed to process payment: $e');
      setState(() => _isProcessing = false);
    }
  }

  Future<void> _startSession() async {
    if (_verifiedBooking == null) return;
    
    setState(() => _isProcessing = true);
    
    final isVIP = _verifiedBooking!['isVIP'] == true;
    final bookingId = _verifiedBooking!['id'];
    final slotId = _verifiedBooking!['slotId'];
    final userId = _verifiedBooking!['userId'] ?? bookingId;
    final slotNumber = _verifiedBooking!['slotNumber'];
    final campus = _verifiedBooking!['campus'];
    
    if (slotId == null || slotId.isEmpty) {
      _showError('Slot ID is missing');
      setState(() => _isProcessing = false);
      return;
    }
    
    try {
      final sessionId = DateTime.now().millisecondsSinceEpoch.toString();
      
      await FirebaseFirestore.instance.collection('sessions').doc(sessionId).set({
        'sessionId': sessionId,
        'bookingId': isVIP ? null : bookingId,
        'vipMemberId': isVIP ? bookingId : null,
        'slotId': slotId,
        'userId': isVIP ? bookingId : userId,
        'userEmail': _verifiedBooking!['userEmail'],
        'userName': _verifiedBooking!['userName'],
        'userSurname': _verifiedBooking!['userSurname'],
        'vehiclePlate': _verifiedBooking!['vehiclePlate'] ?? '',
        'startTime': FieldValue.serverTimestamp(),
        'status': 'active',
        'slotNumber': slotNumber,
        'campus': campus,
        'isVIP': isVIP,
        'pinCode': _verifiedBooking!['pinCode'], // Store PIN in session for lookup
      });
      
      if (!isVIP) {
        await FirebaseFirestore.instance
            .collection('bookings')
            .doc(bookingId)
            .update({
              'status': 'session_started',
              'sessionId': sessionId,
              'entryTime': FieldValue.serverTimestamp(),
            });
      }
      
      await FirebaseFirestore.instance
          .collection('parking_slots')
          .doc(slotId)
          .update({
            'status': '1',
            'currentSessionId': sessionId,
            'currentUserId': isVIP ? bookingId : userId,
          });
      
      _showSuccess(isVIP ? 'VIP Entry granted!' : 'Session started!');
      setState(() {
        _verifiedBooking = null;
        _scanResult = '';
        _isProcessing = false;
      });
      
    } catch (e) {
      print('Error starting session: $e');
      _showError('Failed to start session: ${e.toString()}');
      setState(() => _isProcessing = false);
    }
  }

  Future<void> _declineSession() async {
    if (_verifiedBooking == null) return;
    
    setState(() => _isProcessing = true);
    
    final bookingId = _verifiedBooking!['id'];
    final slotId = _verifiedBooking!['slotId'];
    final isVIP = _verifiedBooking!['isVIP'] == true;
    
    try {
      if (!isVIP) {
        await FirebaseFirestore.instance
            .collection('bookings')
            .doc(bookingId)
            .update({
              'status': 'declined',
              'declinedAt': FieldValue.serverTimestamp(),
            });
      }
      
      if (slotId != null && slotId.isNotEmpty) {
        await FirebaseFirestore.instance
            .collection('parking_slots')
            .doc(slotId)
            .update({
              'status': isVIP ? '2' : '0',
            });
      }
      
      _showSuccess('Session declined.');
      setState(() {
        _verifiedBooking = null;
        _scanResult = '';
        _isProcessing = false;
      });
      
    } catch (e) {
      _showError('Failed to decline session: ${e.toString()}');
      setState(() => _isProcessing = false);
    }
  }

  Future<void> _endSession() async {
    if (_verifiedBooking == null) return;
    
    setState(() => _isProcessing = true);
    
    final sessionId = _verifiedBooking!['sessionId'];
    final slotId = _verifiedBooking!['slotId'];
    final isVIP = _verifiedBooking!['isVIP'] == true;
    
    if (sessionId == null) {
      _showError('No active session found to end');
      setState(() => _isProcessing = false);
      return;
    }
    
    try {
      await FirebaseFirestore.instance
          .collection('sessions')
          .doc(sessionId)
          .update({
            'status': 'ended',
            'endTime': FieldValue.serverTimestamp(),
          });
      
      // Update the booking status if it's a regular booking
      if (!isVIP && _verifiedBooking!['id'] != null) {
        await FirebaseFirestore.instance
            .collection('bookings')
            .doc(_verifiedBooking!['id'])
            .update({
              'status': 'completed',
              'exitTime': FieldValue.serverTimestamp(),
            });
      }
      
      await FirebaseFirestore.instance
          .collection('parking_slots')
          .doc(slotId)
          .update({
            'status': isVIP ? '2' : '0',
            'currentSessionId': null,
            'currentUserId': null,
          });
      
      _showSuccess(isVIP ? 'Exit recorded! Slot reserved for next use.' : 'Session ended!');
      setState(() {
        _verifiedBooking = null;
        _scanResult = '';
        _isProcessing = false;
      });
      
    } catch (e) {
      _showError('Failed to end session: ${e.toString()}');
      setState(() => _isProcessing = false);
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

  void _showPinDialog() {
    _pinController.clear();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Enter PIN Code'),
        content: TextField(
          controller: _pinController,
          keyboardType: TextInputType.number,
          maxLength: 6,
          decoration: const InputDecoration(
            hintText: 'Enter 6-digit PIN',
            border: OutlineInputBorder(),
          ),
          style: const TextStyle(fontSize: 24, letterSpacing: 4),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _verifyByPIN();
            },
            child: const Text('Verify'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool hasActiveSession = _verifiedBooking != null && _verifiedBooking!['hasActiveSession'] == true;
    final bool isCompleted = _verifiedBooking != null && _verifiedBooking!['status'] == 'completed';
    final bool isDeclined = _verifiedBooking != null && _verifiedBooking!['status'] == 'declined';
    final bool hasOutstandingFine = _verifiedBooking != null && (_verifiedBooking!['outstandingFine'] ?? 0) > 0;
    final bool isVIP = _verifiedBooking != null && _verifiedBooking!['isVIP'] == true;
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gate Control'),
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.pin), 
            onPressed: _showPinDialog, 
            tooltip: 'Enter PIN'
          ),
          IconButton(
            icon: const Icon(Icons.flash_on), 
            onPressed: () => cameraController.toggleTorch(), 
            tooltip: 'Toggle Torch'
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            flex: 2,
            child: MobileScanner(
              controller: cameraController,
              onDetect: (capture) {
                if (_isProcessing) return;
                
                final barcode = capture.barcodes.first;
                
                final String? code = barcode.rawValue;
                if (code == null) return;
                
                _isProcessing = true;
                _verifyAndProcess(code);
              },
            ),
          ),
          
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.2), blurRadius: 10)],
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(
                      _scanResult.contains('✅') ? Icons.check_circle :
                      _scanResult.contains('❌') ? Icons.error :
                      _scanResult.contains('⚠️') ? Icons.warning :
                      Icons.qr_code_scanner,
                      color: _scanResult.contains('✅') ? Colors.green :
                             _scanResult.contains('❌') ? Colors.red :
                             _scanResult.contains('⚠️') ? Colors.orange :
                             Colors.blue,
                      size: 30,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _scanResult.isEmpty ? 'Scan QR code or enter PIN' : _scanResult,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: _scanResult.contains('✅') ? Colors.green :
                                 _scanResult.contains('❌') ? Colors.red :
                                 _scanResult.contains('⚠️') ? Colors.orange :
                                 Colors.black,
                        ),
                      ),
                    ),
                  ],
                ),
                
                if (_verifiedBooking != null && !isCompleted && !isDeclined) ...[
                  const Divider(height: 24),
                  _buildBookingDetails(_verifiedBooking!),
                  const SizedBox(height: 16),
                  
                  if (hasOutstandingFine && !isVIP) ...[
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _isProcessing ? null : _collectPayment,
                        icon: const Icon(Icons.payment),
                        label: Text('Collect Payment: R${_verifiedBooking!['outstandingFine']}'),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  
                  if (!hasActiveSession && (!hasOutstandingFine || isVIP)) ...[
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _isProcessing ? null : _startSession,
                            icon: const Icon(Icons.login),
                            label: Text(isVIP ? 'Allow VIP Entry' : 'Allow Entry'),
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _isProcessing ? null : _declineSession,
                            icon: const Icon(Icons.cancel),
                            label: const Text('Decline'),
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                          ),
                        ),
                      ],
                    ),
                  ] else if (hasActiveSession && (!hasOutstandingFine || isVIP)) ...[
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _isProcessing ? null : _endSession,
                        icon: const Icon(Icons.logout),
                        label: Text(isVIP ? 'Allow VIP Exit' : 'Allow Exit'),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                      ),
                    ),
                  ],
                ],
                
                if (_verifiedBooking != null && isCompleted) ...[
                  const Divider(height: 24),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Colors.green.shade100, borderRadius: BorderRadius.circular(8)),
                    child: const Row(
                      children: [
                        Icon(Icons.check_circle, color: Colors.green),
                        SizedBox(width: 8),
                        Expanded(child: Text('This session has been completed', style: TextStyle(color: Colors.green))),
                      ],
                    ),
                  ),
                ],
                
                if (_verifiedBooking != null && isDeclined) ...[
                  const Divider(height: 24),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: Colors.red.shade100, borderRadius: BorderRadius.circular(8)),
                    child: const Row(
                      children: [
                        Icon(Icons.cancel, color: Colors.red),
                        SizedBox(width: 8),
                        Expanded(child: Text('This booking has been declined', style: TextStyle(color: Colors.red))),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBookingDetails(Map<String, dynamic> booking) {
    final hasFine = (booking['outstandingFine'] ?? 0) > 0 && !booking['isVIP'];
    final isVIP = booking['isVIP'] == true;
    
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isVIP ? Colors.purple.shade50 : (hasFine ? Colors.red.shade50 : Colors.blue.shade50),
        borderRadius: BorderRadius.circular(12),
        border: isVIP ? Border.all(color: Colors.purple) : (hasFine ? Border.all(color: Colors.red) : null),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isVIP)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: Colors.purple, borderRadius: BorderRadius.circular(12)),
              child: const Text('VIP MEMBER', style: TextStyle(color: Colors.white, fontSize: 10)),
            ),
          const Text('Booking Details:', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text('Name: ${booking['userName']} ${booking['userSurname']}'),
          Text('Email: ${booking['userEmail']}'),
          Text('Vehicle: ${booking['vehiclePlate'] ?? 'N/A'}'),
          Text('Slot: ${booking['slotNumber']}'),
          Text('Campus: ${booking['campus']}'),
          Text('Status: ${booking['hasActiveSession'] == true ? 'Parked' : 'Waiting Entry'}'),
          Text('PIN: ${booking['pinCode']}', style: const TextStyle(fontWeight: FontWeight.bold)),
          if (hasFine)
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: Colors.red.shade100, borderRadius: BorderRadius.circular(8)),
              child: Row(
                children: [
                  const Icon(Icons.warning, color: Colors.red),
                  const SizedBox(width: 8),
                  Expanded(child: Text('⚠️ Outstanding Fine: R${booking['outstandingFine']}', style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold))),
                ],
              ),
            ),
        ],
      ),
    );
  }
}