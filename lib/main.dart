import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'screens/splash_screen.dart';
import 'screens/login_screen.dart';
import 'screens/main_app_screen.dart';
import 'screens/admin_dashboard_screen.dart';
import 'screens/field_worker_dashboard_screen.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  // Run this only once to create all 250 slots
  // await _createAllSlots();
  
  // Fix existing users who don't have a Firestore document
  await _fixExistingUsers();
  
  // Start no-show booking checker
  _startNoShowChecker();
  
  // Start overstay checker
  _startOverstayChecker();
  
  // Start 15-minute alert checker
  _startAlertChecker();
  
  runApp(const ParkingFinderApp());
}

// ============================================================
// 15-MINUTE ALERT CHECKER - Runs every minute
// ============================================================
void _startAlertChecker() {
  Timer.periodic(const Duration(minutes: 1), (timer) async {
    final now = DateTime.now();
    
    final activeSessions = await FirebaseFirestore.instance
        .collection('sessions')
        .where('status', isEqualTo: 'active')
        .get();
    
    for (var doc in activeSessions.docs) {
      final data = doc.data();
      final bookingDoc = await FirebaseFirestore.instance
          .collection('bookings')
          .doc(data['bookingId'])
          .get();
      
      if (bookingDoc.exists) {
        final bookingData = bookingDoc.data() as Map<String, dynamic>;
        final endTime = bookingData['endTime']?.toDate();
        
        if (endTime != null) {
          final timeUntilEnd = endTime.difference(now);
          
          if (timeUntilEnd.inMinutes <= 15 && timeUntilEnd.inMinutes >= 14) {
            await FirebaseFirestore.instance.collection('announcements').add({
              'title': '⏰ Parking Session Ending Soon',
              'message': 'Your parking session at slot ${data['slotNumber']} will end in 15 minutes. Please move your vehicle to avoid overstay fines of R200 per day.',
              'slotNumber': data['slotNumber'],
              'userEmail': data['userEmail'],
              'userName': data['userName'],
              'timestamp': FieldValue.serverTimestamp(),
              'sentBy': 'System',
              'type': 'time_alert',
            });
            
            print('15-minute end alert sent to: ${data['userEmail']} for slot ${data['slotNumber']}');
          }
        }
      }
    }
    
    final upcomingBookings = await FirebaseFirestore.instance
        .collection('bookings')
        .where('status', isEqualTo: 'active')
        .where('startTime', isGreaterThan: Timestamp.fromDate(now))
        .get();
    
    for (var doc in upcomingBookings.docs) {
      final data = doc.data();
      final startTime = data['startTime']?.toDate();
      
      if (startTime != null) {
        final timeUntilStart = startTime.difference(now);
        
        if (timeUntilStart.inMinutes <= 15 && timeUntilStart.inMinutes >= 14) {
          await FirebaseFirestore.instance.collection('announcements').add({
            'title': '🚗 Parking Session Starting Soon',
            'message': 'Your parking session at slot ${data['slotNumber']} starts in 15 minutes. Please arrive on time to avoid no-show fees of R200.',
            'slotNumber': data['slotNumber'],
            'userEmail': data['userEmail'],
            'userName': data['userName'],
            'timestamp': FieldValue.serverTimestamp(),
            'sentBy': 'System',
            'type': 'start_alert',
          });
          
          print('15-minute start alert sent to: ${data['userEmail']} for slot ${data['slotNumber']}');
        }
      }
    }
  });
}

// ============================================================
// NO-SHOW BOOKING CHECKER - Runs every minute
// ============================================================
void _startNoShowChecker() {
  Timer.periodic(const Duration(minutes: 1), (timer) async {
    final now = DateTime.now();
    final fifteenMinutesAgo = now.subtract(const Duration(minutes: 15));
    
    final noShowBookings = await FirebaseFirestore.instance
        .collection('bookings')
        .where('status', isEqualTo: 'active')
        .where('startTime', isLessThan: Timestamp.fromDate(fifteenMinutesAgo))
        .get();
    
    for (var doc in noShowBookings.docs) {
      final data = doc.data();
      final userId = data['userId'];
      
      await doc.reference.update({
        'status': 'noShow',
        'cancelledAt': FieldValue.serverTimestamp(),
      });
      
      await FirebaseFirestore.instance.collection('users').doc(userId).update({
        'outstandingFine': FieldValue.increment(200),
      });
      
      await FirebaseFirestore.instance
          .collection('parking_slots')
          .doc(data['slotId'])
          .update({
            'status': '0',
            'currentBookingId': null,
          });
      
      await FirebaseFirestore.instance.collection('announcements').add({
        'title': '❌ No-Show Penalty Applied',
        'message': 'You did not arrive for your booking at slot ${data['slotNumber']}. A R200 fine has been added to your account.',
        'slotNumber': data['slotNumber'],
        'userEmail': data['userEmail'],
        'userName': data['userName'],
        'timestamp': FieldValue.serverTimestamp(),
        'sentBy': 'System',
        'type': 'penalty',
      });
      
      print('No-show booking cancelled for user: ${data['userEmail']} - Fine added R200');
    }
  });
}

// ============================================================
// OVERSTAY CHECKER - Runs every minute
// ============================================================
void _startOverstayChecker() {
  Timer.periodic(const Duration(minutes: 1), (timer) async {
    final now = DateTime.now();
    
    final overstaySessions = await FirebaseFirestore.instance
        .collection('sessions')
        .where('status', isEqualTo: 'active')
        .get();
    
    for (var doc in overstaySessions.docs) {
      final data = doc.data();
      final bookingDoc = await FirebaseFirestore.instance
          .collection('bookings')
          .doc(data['bookingId'])
          .get();
      
      if (bookingDoc.exists) {
        final bookingData = bookingDoc.data() as Map<String, dynamic>;
        final endTime = bookingData['endTime']?.toDate();
        
        if (endTime != null && now.isAfter(endTime)) {
          final overstayMinutes = now.difference(endTime).inMinutes;
          final overstayDays = (overstayMinutes / 1440).ceil();
          final fine = overstayDays * 200;
          
          await doc.reference.update({
            'status': 'overstay',
            'overstayMinutes': overstayMinutes,
          });
          
          await FirebaseFirestore.instance.collection('users').doc(data['userId']).update({
            'outstandingFine': FieldValue.increment(fine),
          });
          
          await FirebaseFirestore.instance.collection('announcements').add({
            'title': '⚠️ Overstay Penalty Applied',
            'message': 'You have overstayed your parking session at slot ${data['slotNumber']} by $overstayMinutes minutes. A fine of R$fine has been added to your account.',
            'slotNumber': data['slotNumber'],
            'userEmail': data['userEmail'],
            'userName': data['userName'],
            'timestamp': FieldValue.serverTimestamp(),
            'sentBy': 'System',
            'type': 'penalty',
          });
          
          print('Overstay detected for user: ${data['userEmail']} - Fine added R$fine');
        }
      }
    }
  });
}

// ============================================================
// CREATE ALL 50 SLOTS FOR EACH CAMPUS (250 TOTAL)
// ============================================================
Future<void> _createAllSlots() async {
  final List<Map<String, dynamic>> campuses = [
    {'name': 'Steve Biko Campus', 'code': 'SB', 'lat': -29.853194, 'lng': 31.005028},
    {'name': 'ML Sultan Campus', 'code': 'ML', 'lat': -29.849972, 'lng': 31.009472},
    {'name': 'Ritson Campus', 'code': 'RC', 'lat': -29.852389, 'lng': 31.007417},
    {'name': 'City Campus', 'code': 'CC', 'lat': -29.861389, 'lng': 31.010444},
    {'name': 'Brickfield Campus', 'code': 'BF', 'lat': -29.844139, 'lng': 30.988167},
  ];
  
  for (var campus in campuses) {
    final existingSlots = await FirebaseFirestore.instance
        .collection('parking_slots')
        .where('campus', isEqualTo: campus['name'])
        .limit(1)
        .get();
    
    if (existingSlots.docs.isNotEmpty) {
      print('Slots already exist for ${campus['name']}, skipping creation');
      continue;
    }
    
    print('Creating 50 slots for ${campus['name']}...');
    
    for (int i = 1; i <= 50; i++) {
      final slotNumber = 'P$i';
      final String lotNumber;
      if (i <= 30) {
        lotNumber = 'P1';
      } else if (i <= 40) {
        lotNumber = 'P2';
      } else {
        lotNumber = 'P3';
      }
      
      final docId = '${campus['code']}-$lotNumber-${i.toString().padLeft(3, '0')}';
      
      final angle = (i * 18) * (3.14159 / 180);
      final radius = 40.0 + (i % 3) * 15;
      final latOffset = (radius * 0.000009) * (i % 2 == 0 ? 1 : -1);
      final lngOffset = (radius * 0.000011) * (i % 3 == 0 ? 1 : -1);
      
      await FirebaseFirestore.instance.collection('parking_slots').doc(docId).set({
        'campus': campus['name'],
        'slotNumber': slotNumber,
        'lotNumber': lotNumber,
        'status': '0',
        'isAvailable': true,
        'isClosed': false,
        'closedReason': '',
        'latitude': campus['lat'] + latOffset,
        'longitude': campus['lng'] + lngOffset,
        'type': i <= 30 ? '0' : (i <= 40 ? '1' : '2'),
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    print('Created 50 slots for ${campus['name']}');
  }
  print('All 250 slots created successfully!');
}

// ============================================================
// FIX EXISTING USERS - Creates missing user documents
// ============================================================
Future<void> _fixExistingUsers() async {
  final user = FirebaseAuth.instance.currentUser;
  if (user != null) {
    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    
    if (!userDoc.exists) {
      final displayName = user.displayName ?? '';
      final nameParts = displayName.split(' ');
      final firstName = nameParts.isNotEmpty ? nameParts[0] : 'User';
      final lastName = nameParts.length > 1 ? nameParts[1] : '';
      
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set({
            'name': firstName,
            'surname': lastName,
            'email': user.email ?? '',
            'hasDisability': false,
            'userType': 'student',
            'vehiclePlate': '',
            'outstandingFine': 0,
            'createdAt': FieldValue.serverTimestamp(),
          });
      print('Created user document for ${user.uid}');
    } else {
      final userData = userDoc.data() as Map<String, dynamic>;
      final updates = <String, dynamic>{};
      
      if (!userData.containsKey('vehiclePlate')) {
        updates['vehiclePlate'] = '';
      }
      if (!userData.containsKey('outstandingFine')) {
        updates['outstandingFine'] = 0;
      }
      
      if (updates.isNotEmpty) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .update(updates);
        print('Updated user document for ${user.uid}');
      }
    }
  }
}

class ParkingFinderApp extends StatelessWidget {
  const ParkingFinderApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ParkEase - Campus Parking',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.blue,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
      ),
      home: const SplashScreen(), // Use SplashScreen instead of AuthWrapper
      debugShowCheckedModeBanner: false,
    );
  }
}