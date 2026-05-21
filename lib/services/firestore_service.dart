import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/slot.dart';
import '../models/session.dart';
import '../models/booking.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Collection references
  CollectionReference get _slots => _firestore.collection('parking_slots');
  CollectionReference get _sessions => _firestore.collection('sessions');
  CollectionReference get _reports => _firestore.collection('reports');
  CollectionReference get _slotQRCodes => _firestore.collection('slot_qrcodes');
  CollectionReference get _bookings => _firestore.collection('bookings');

  // ============ SLOT METHODS ============

  Stream<List<ParkingSlot>> getAllSlots() {
    return _slots.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return ParkingSlot.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }).toList();
    });
  }

  Stream<List<ParkingSlot>> getSlotsByCampus(String campus) {
    return _slots
        .where('campus', isEqualTo: campus)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            return ParkingSlot.fromMap(doc.data() as Map<String, dynamic>, doc.id);
          }).toList();
        });
  }

  Stream<ParkingSlot?> getSlot(String slotId) {
    return _slots.doc(slotId).snapshots().map((doc) {
      if (doc.exists) {
        return ParkingSlot.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }
      return null;
    });
  }

  Future<void> updateSlotStatus(String slotId, SlotStatus status, {String? sessionId, String? userId}) async {
    await _slots.doc(slotId).update({
      'status': status.index.toString(),
      'currentSessionId': sessionId,
      'currentUserId': userId,
      'sessionStartTime': status == SlotStatus.taken ? FieldValue.serverTimestamp() : null,
    });
  }

  // ============ BOOKING METHODS ============

  String _generateUniquePin() {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final random = (timestamp % 900000) + 100000;
    return random.toString();
  }

  // Create a new booking
  Future<Booking> createBooking({
    required String slotId,
    required String campus,
    required String lotNumber,
    required String slotNumber,
    required int validMinutes,
    required DateTime startTime,
    required DateTime endTime,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not logged in');
    
    final userDoc = await _firestore.collection('users').doc(user.uid).get();
    final userData = userDoc.data();
    
    final name = userData?['name'] ?? '';
    final surname = userData?['surname'] ?? '';
    final vehiclePlate = userData?['vehiclePlate'] ?? '';
    
    final bookingId = _bookings.doc().id;
    final pinCode = _generateUniquePin();
    
    // Generate QR code data
    final qrData = {
      'bookingId': bookingId,
      'slotId': slotId,
      'campus': campus,
      'lotNumber': lotNumber,
      'slotNumber': slotNumber,
      'userName': name,
      'userSurname': surname,
      'userEmail': user.email ?? '',
      'vehiclePlate': vehiclePlate,
      'startTime': startTime.toIso8601String(),
      'endTime': endTime.toIso8601String(),
      'pinCode': pinCode,
    };
    final qrCodeData = qrData.toString();
    
    final booking = Booking(
      bookingId: bookingId,
      slotId: slotId,
      userId: user.uid,
      userEmail: user.email ?? '',
      userName: name,
      userSurname: surname,
      vehiclePlate: vehiclePlate,
      pinCode: pinCode,
      qrCodeData: qrCodeData,
      bookingTime: DateTime.now(),
      validUntil: startTime.subtract(const Duration(minutes: 30)),
      status: BookingStatus.active,
      campus: campus,
      lotNumber: lotNumber,
      slotNumber: slotNumber,
      startTime: startTime,
      endTime: endTime,
      agreedToRules: true,
      entryTime: null,
      parkingStartTime: null,
      exitTime: null,
    );
    
    await _bookings.doc(bookingId).set(booking.toMap());
    return booking;
  }

  Stream<List<Booking>> getUserBookings() {
    final user = _auth.currentUser;
    if (user == null) return Stream.value([]);
    
    return _bookings
        .where('userId', isEqualTo: user.uid)
        .orderBy('bookingTime', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            return Booking.fromMap(doc.data() as Map<String, dynamic>, doc.id);
          }).toList();
        });
  }

  Future<Booking?> getUserActiveBooking() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    
    final querySnapshot = await _bookings
        .where('userId', isEqualTo: user.uid)
        .where('status', isEqualTo: BookingStatus.active.index)
        .limit(1)
        .get();
    
    if (querySnapshot.docs.isEmpty) return null;
    
    return Booking.fromMap(
      querySnapshot.docs.first.data() as Map<String, dynamic>,
      querySnapshot.docs.first.id,
    );
  }

  Future<void> cancelBooking(String bookingId) async {
    await _bookings.doc(bookingId).update({
      'status': BookingStatus.cancelled.index,
    });
  }

  // ============ GUARD MANAGEMENT METHODS ============

  Stream<List<Booking>> getActiveBookings() {
    return _bookings
        .where('status', isEqualTo: BookingStatus.active.index)
        .orderBy('bookingTime', descending: false)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            return Booking.fromMap(doc.data() as Map<String, dynamic>, doc.id);
          }).toList();
        });
  }

  Stream<List<Booking>> getVerifiedBookings() {
    return _bookings
        .where('status', isEqualTo: BookingStatus.verified.index)
        .orderBy('entryTime', descending: false)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            return Booking.fromMap(doc.data() as Map<String, dynamic>, doc.id);
          }).toList();
        });
  }

  Stream<List<Booking>> getParkedVehicles() {
    return _bookings
        .where('status', isEqualTo: BookingStatus.parked.index)
        .orderBy('parkingStartTime', descending: false)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            return Booking.fromMap(doc.data() as Map<String, dynamic>, doc.id);
          }).toList();
        });
  }

  Stream<List<Booking>> getCompletedBookings() {
    return _bookings
        .where('status', isEqualTo: BookingStatus.completed.index)
        .orderBy('exitTime', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            return Booking.fromMap(doc.data() as Map<String, dynamic>, doc.id);
          }).toList();
        });
  }

  Future<Booking?> verifyAndAllowEntry(String pinCode) async {
    try {
      final querySnapshot = await _bookings
          .where('pinCode', isEqualTo: pinCode)
          .where('status', isEqualTo: BookingStatus.active.index)
          .limit(1)
          .get();
      
      if (querySnapshot.docs.isEmpty) return null;
      
      final doc = querySnapshot.docs.first;
      final booking = Booking.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      
      if (booking.isExpired) {
        await _bookings.doc(booking.bookingId).update({
          'status': BookingStatus.expired.index,
        });
        return null;
      }
      
      await _bookings.doc(booking.bookingId).update({
        'status': BookingStatus.verified.index,
        'entryTime': FieldValue.serverTimestamp(),
      });
      
      return booking;
    } catch (e) {
      print('Error verifying PIN: $e');
      return null;
    }
  }

  Future<Booking?> verifyBookingPIN(String pinCode) async {
    try {
      final querySnapshot = await _bookings
          .where('pinCode', isEqualTo: pinCode)
          .where('status', isEqualTo: BookingStatus.active.index)
          .limit(1)
          .get();
      
      if (querySnapshot.docs.isEmpty) return null;
      
      final doc = querySnapshot.docs.first;
      final booking = Booking.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      
      if (booking.isExpired) {
        await _bookings.doc(booking.bookingId).update({
          'status': BookingStatus.expired.index,
        });
        return null;
      }
      
      return booking;
    } catch (e) {
      print('Error verifying PIN: $e');
      return null;
    }
  }

  Future<void> markBookingAsUsed(String bookingId) async {
    try {
      await _bookings.doc(bookingId).update({
        'status': BookingStatus.verified.index,
        'entryTime': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error marking booking as used: $e');
    }
  }

  Future<void> markAsParked(String bookingId) async {
    await _bookings.doc(bookingId).update({
      'status': BookingStatus.parked.index,
      'parkingStartTime': FieldValue.serverTimestamp(),
    });
  }

  Future<void> completeParking(String bookingId) async {
    await _bookings.doc(bookingId).update({
      'status': BookingStatus.completed.index,
      'exitTime': FieldValue.serverTimestamp(),
    });
  }

  Future<String?> getPinCodeForSlot(String slotId) async {
    try {
      final doc = await _slotQRCodes.doc(slotId).get();
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>?;
        if (data != null && data.containsKey('pinCode')) {
          final pinValue = data['pinCode'];
          if (pinValue is String) {
            return pinValue;
          } else if (pinValue is int) {
            return pinValue.toString();
          } else {
            return pinValue?.toString();
          }
        }
      }
      return null;
    } catch (e) {
      print('Error getting PIN: $e');
      return null;
    }
  }

  // Add these methods to your FirestoreService class

// ============ VIP MEMBER METHODS ============

Future<Map<String, dynamic>?> verifyVIPByPIN(String pinCode) async {
  try {
    final querySnapshot = await _firestore
        .collection('vip_members')
        .where('pinCode', isEqualTo: pinCode)
        .where('isActive', isEqualTo: true)
        .limit(1)
        .get();
    
    if (querySnapshot.docs.isEmpty) return null;
    
    final doc = querySnapshot.docs.first;
    final data = doc.data();
    
    return {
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
    };
  } catch (e) {
    print('Error verifying VIP PIN: $e');
    return null;
  }
}

Future<Map<String, dynamic>?> verifyVIPByQR(String qrData) async {
  try {
    // Extract memberId from QR data
    String memberId = '';
    if (qrData.contains('memberId')) {
      final cleanInput = qrData.replaceAll('{', '').replaceAll('}', '');
      final parts = cleanInput.split(', ');
      for (var part in parts) {
        if (part.contains('memberId')) {
          memberId = part.split(': ')[1].replaceAll('"', '');
          break;
        }
      }
    }
    
    if (memberId.isEmpty) return null;
    
    final doc = await _firestore.collection('vip_members').doc(memberId).get();
    
    if (!doc.exists) return null;
    
    final data = doc.data() as Map<String, dynamic>;
    if (data['isActive'] != true) return null;
    
    return {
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
    };
  } catch (e) {
    print('Error verifying VIP QR: $e');
    return null;
  }
}

Future<bool> hasVIPActiveSession(String memberId) async {
  try {
    final today = DateTime.now();
    final startOfDay = DateTime(today.year, today.month, today.day);
    
    final querySnapshot = await _firestore
        .collection('sessions')
        .where('vipMemberId', isEqualTo: memberId)
        .where('status', isEqualTo: 'active')
        .where('startTime', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
        .get();
    
    return querySnapshot.docs.isNotEmpty;
  } catch (e) {
    print('Error checking VIP session: $e');
    return false;
  }
}

Future<String?> startVIPSession({
  required String memberId,
  required String slotId,
  required String slotNumber,
  required String campus,
  required String userName,
  required String userSurname,
  required String userEmail,
  required String vehiclePlate,
}) async {
  try {
    final sessionId = DateTime.now().millisecondsSinceEpoch.toString();
    
    await _firestore.collection('sessions').doc(sessionId).set({
      'sessionId': sessionId,
      'vipMemberId': memberId,
      'slotId': slotId,
      'userId': memberId,
      'userEmail': userEmail,
      'userName': userName,
      'userSurname': userSurname,
      'vehiclePlate': vehiclePlate,
      'startTime': FieldValue.serverTimestamp(),
      'status': 'active',
      'slotNumber': slotNumber,
      'campus': campus,
      'isVIP': true,
    });
    
    await _firestore
        .collection('parking_slots')
        .doc(slotId)
        .update({
          'status': '1',
          'currentSessionId': sessionId,
          'currentUserId': memberId,
        });
    
    return sessionId;
  } catch (e) {
    print('Error starting VIP session: $e');
    return null;
  }
}

Future<void> endVIPSession(String sessionId, String slotId) async {
  try {
    await _firestore.collection('sessions').doc(sessionId).update({
      'status': 'ended',
      'endTime': FieldValue.serverTimestamp(),
    });
    
    await _firestore
        .collection('parking_slots')
        .doc(slotId)
        .update({
          'status': '2', // Reserved for VIP
          'currentSessionId': null,
          'currentUserId': null,
        });
  } catch (e) {
    print('Error ending VIP session: $e');
  }
}

  // ============ SESSION METHODS ============

  Future<String> startSession({
    required String slotId,
    required String startedVia,
    int timeLimitMinutes = 120,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not logged in');

    final sessionId = _sessions.doc().id;
    final session = ParkingSession(
      sessionId: sessionId,
      slotId: slotId,
      userId: user.uid,
      userEmail: user.email ?? '',
      status: SessionStatus.active,
      startTime: DateTime.now(),
      timeLimitMinutes: timeLimitMinutes,
      startedVia: startedVia,
    );

    await _sessions.doc(sessionId).set(session.toMap());
    await updateSlotStatus(slotId, SlotStatus.taken, sessionId: sessionId, userId: user.uid);

    return sessionId;
  }

  Future<void> endSession(String sessionId, String slotId) async {
    await _sessions.doc(sessionId).update({
      'status': SessionStatus.ended.index,
      'endTime': FieldValue.serverTimestamp(),
    });
    await updateSlotStatus(slotId, SlotStatus.available);
  }

  Stream<ParkingSession?> getActiveSessionForUser() {
    final user = _auth.currentUser;
    if (user == null) return Stream.value(null);

    return _sessions
        .where('userId', isEqualTo: user.uid)
        .where('status', isEqualTo: SessionStatus.active.index)
        .snapshots()
        .map((snapshot) {
          if (snapshot.docs.isEmpty) return null;
          final doc = snapshot.docs.first;
          return ParkingSession.fromMap(doc.data() as Map<String, dynamic>, doc.id);
        });
  }

  Future<ParkingSession?> getActiveSessionForSlot(String slotId) async {
    final querySnapshot = await _sessions
        .where('slotId', isEqualTo: slotId)
        .where('status', isEqualTo: SessionStatus.active.index)
        .limit(1)
        .get();

    if (querySnapshot.docs.isEmpty) return null;
    final doc = querySnapshot.docs.first;
    return ParkingSession.fromMap(doc.data() as Map<String, dynamic>, doc.id);
  }

  Future<ParkingSession?> getUserCurrentSession() async {
    final user = _auth.currentUser;
    if (user == null) return null;

    final querySnapshot = await _sessions
        .where('userId', isEqualTo: user.uid)
        .where('status', isEqualTo: SessionStatus.active.index)
        .limit(1)
        .get();

    if (querySnapshot.docs.isEmpty) return null;
    final doc = querySnapshot.docs.first;
    return ParkingSession.fromMap(doc.data() as Map<String, dynamic>, doc.id);
  }

  // ============ REPORT METHODS ============

  Future<void> addReport({
    required String slotId,
    required String issueType,
    String? photoUrl,
    String? description,
  }) async {
    final user = _auth.currentUser;
    await _reports.add({
      'slotId': slotId,
      'userId': user?.uid,
      'userEmail': user?.email,
      'issueType': issueType,
      'description': description,
      'photoUrl': photoUrl,
      'timestamp': FieldValue.serverTimestamp(),
      'status': 'pending',
    });
  }

  Stream<List<QueryDocumentSnapshot>> getReportsForSlot(String slotId) {
    return _reports
        .where('slotId', isEqualTo: slotId)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs);
  }

  // ============ PERMIT METHODS ============

  Future<bool> userHasValidPermit() async {
    final user = _auth.currentUser;
    if (user == null) return false;

    final doc = await _firestore
        .collection('permits')
        .doc(user.uid)
        .get();

    if (!doc.exists) return false;
    
    final data = doc.data() as Map<String, dynamic>;
    final expiryDate = (data['expiryDate'] as Timestamp).toDate();
    
    return expiryDate.isAfter(DateTime.now());
  }
}

