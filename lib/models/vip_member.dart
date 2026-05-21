import 'package:cloud_firestore/cloud_firestore.dart';

class VIPMember {
  final String id;
  final String name;
  final String surname;
  final String email;
  final String vehiclePlate;
  final int type;
  final String campus;
  final String slotNumber;
  final String slotId;
  final String pinCode;
  final String qrCodeData;
  final bool isActive;
  final DateTime createdAt;

  VIPMember({
    required this.id,
    required this.name,
    required this.surname,
    required this.email,
    required this.vehiclePlate,
    required this.type,
    required this.campus,
    required this.slotNumber,
    required this.slotId,
    required this.pinCode,
    required this.qrCodeData,
    required this.isActive,
    required this.createdAt,
  });

  String get fullName => '$name $surname';
  
  String get memberTypeText {
    switch (type) {
      case 0: return 'HOD';
      case 1: return 'Manager';
      case 2: return 'Senior Staff';
      case 3: return 'Permanent Guest';
      default: return 'Member';
    }
  }

  factory VIPMember.fromMap(Map<String, dynamic> map, String id) {
    return VIPMember(
      id: id,
      name: map['name']?.toString() ?? '',
      surname: map['surname']?.toString() ?? '',
      email: map['email']?.toString() ?? '',
      vehiclePlate: map['vehiclePlate']?.toString() ?? '',
      type: map['type'] ?? 0,
      campus: map['campus']?.toString() ?? '',
      slotNumber: map['slotNumber']?.toString() ?? '',
      slotId: map['slotId']?.toString() ?? '',
      pinCode: map['pinCode']?.toString() ?? '',
      qrCodeData: map['qrCodeData']?.toString() ?? '',
      isActive: map['isActive'] ?? true,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'surname': surname,
      'email': email,
      'vehiclePlate': vehiclePlate,
      'type': type,
      'campus': campus,
      'slotNumber': slotNumber,
      'slotId': slotId,
      'pinCode': pinCode,
      'qrCodeData': qrCodeData,
      'isActive': isActive,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}