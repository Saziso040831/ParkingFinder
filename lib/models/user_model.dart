import 'package:cloud_firestore/cloud_firestore.dart';

class AppUser {
  final String uid;
  final String name;
  final String surname;
  final String email;
  final bool hasDisability;
  final String userType;
  final String vehiclePlate;
  final int outstandingFine;
  final DateTime createdAt;

  AppUser({
    required this.uid,
    required this.name,
    required this.surname,
    required this.email,
    required this.hasDisability,
    required this.userType,
    required this.vehiclePlate,
    required this.outstandingFine,
    required this.createdAt,
  });

  String get fullName => '$name $surname';
  
  bool get hasOutstandingFine => outstandingFine > 0;

  factory AppUser.fromMap(Map<String, dynamic> map, String uid) {
    return AppUser(
      uid: uid,
      name: map['name'] ?? '',
      surname: map['surname'] ?? '',
      email: map['email'] ?? '',
      hasDisability: map['hasDisability'] ?? false,
      userType: map['userType'] ?? 'student',
      vehiclePlate: map['vehiclePlate'] ?? '',
      outstandingFine: map['outstandingFine'] ?? 0,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'surname': surname,
      'email': email,
      'hasDisability': hasDisability,
      'userType': userType,
      'vehiclePlate': vehiclePlate,
      'outstandingFine': outstandingFine,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}