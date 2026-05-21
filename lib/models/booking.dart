import 'package:cloud_firestore/cloud_firestore.dart';

enum BookingStatus {
  active,
  verified,
  parked,
  completed,
  expired,
  cancelled,
  noShow,  // NEW
}

class Booking {
  final String bookingId;
  final String slotId;
  final String userId;
  final String userEmail;
  final String userName;
  final String userSurname;
  final String vehiclePlate;  // NEW
  final String pinCode;
  final String qrCodeData;
  final DateTime bookingTime;
  final DateTime validUntil;
  final BookingStatus status;
  final String campus;
  final String lotNumber;
  final String slotNumber;
  final DateTime startTime;
  final DateTime endTime;
  final bool agreedToRules;  // NEW
  final DateTime? entryTime;
  final DateTime? parkingStartTime;
  final DateTime? exitTime;

  Booking({
    required this.bookingId,
    required this.slotId,
    required this.userId,
    required this.userEmail,
    required this.userName,
    required this.userSurname,
    required this.vehiclePlate,
    required this.pinCode,
    required this.qrCodeData,
    required this.bookingTime,
    required this.validUntil,
    required this.status,
    required this.campus,
    required this.lotNumber,
    required this.slotNumber,
    required this.startTime,
    required this.endTime,
    required this.agreedToRules,
    this.entryTime,
    this.parkingStartTime,
    this.exitTime,
  });

  String get fullName => '$userName $userSurname';
  
  bool get isExpired => DateTime.now().isAfter(validUntil) && status != BookingStatus.completed;
  
  bool get isActive => status == BookingStatus.active && !isExpired;
  
  bool get isParked => status == BookingStatus.parked;
  
  bool get isNoShow => status == BookingStatus.noShow;

  factory Booking.fromMap(Map<String, dynamic> map, String id) {
    return Booking(
      bookingId: id,
      slotId: map['slotId'] ?? '',
      userId: map['userId'] ?? '',
      userEmail: map['userEmail'] ?? '',
      userName: map['userName'] ?? '',
      userSurname: map['userSurname'] ?? '',
      vehiclePlate: map['vehiclePlate'] ?? '',
      pinCode: map['pinCode'] ?? '',
      qrCodeData: map['qrCodeData'] ?? '',
      bookingTime: (map['bookingTime'] as Timestamp).toDate(),
      validUntil: (map['validUntil'] as Timestamp).toDate(),
      status: BookingStatus.values[map['status'] ?? 0],
      campus: map['campus'] ?? '',
      lotNumber: map['lotNumber'] ?? '',
      slotNumber: map['slotNumber'] ?? '',
      startTime: (map['startTime'] as Timestamp).toDate(),
      endTime: (map['endTime'] as Timestamp).toDate(),
      agreedToRules: map['agreedToRules'] ?? false,
      entryTime: map['entryTime'] != null ? (map['entryTime'] as Timestamp).toDate() : null,
      parkingStartTime: map['parkingStartTime'] != null ? (map['parkingStartTime'] as Timestamp).toDate() : null,
      exitTime: map['exitTime'] != null ? (map['exitTime'] as Timestamp).toDate() : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'slotId': slotId,
      'userId': userId,
      'userEmail': userEmail,
      'userName': userName,
      'userSurname': userSurname,
      'vehiclePlate': vehiclePlate,
      'pinCode': pinCode,
      'qrCodeData': qrCodeData,
      'bookingTime': Timestamp.fromDate(bookingTime),
      'validUntil': Timestamp.fromDate(validUntil),
      'status': status.index,
      'campus': campus,
      'lotNumber': lotNumber,
      'slotNumber': slotNumber,
      'startTime': Timestamp.fromDate(startTime),
      'endTime': Timestamp.fromDate(endTime),
      'agreedToRules': agreedToRules,
      'entryTime': entryTime != null ? Timestamp.fromDate(entryTime!) : null,
      'parkingStartTime': parkingStartTime != null ? Timestamp.fromDate(parkingStartTime!) : null,
      'exitTime': exitTime != null ? Timestamp.fromDate(exitTime!) : null,
    };
  }
}