import 'package:flutter/material.dart';
enum SlotStatus {
  available,   // 0 - Green
  taken,       // 1 - Red
  reserved,    // 2 - Blue
  guest,       // 3 - Yellow
  disabled,    // 4 - Black/Grey
}

enum SlotType {
  standard,    // 0
  disabled,    // 1
  student,     // 2
  staff,       // 3
  guest,       // 4
}

class ParkingSlot {
  final String id;
  final String campus;
  final String lotNumber;
  final String slotNumber;
  final double latitude;
  final double longitude;
  final SlotStatus status;
  final SlotType type;
  final bool isUndercover;
  String? currentSessionId;
  String? currentUserId;
  DateTime? sessionStartTime;

  ParkingSlot({
    required this.id,
    required this.campus,
    required this.lotNumber,
    required this.slotNumber,
    required this.latitude,
    required this.longitude,
    required this.status,
    required this.type,
    this.isUndercover = false,
    this.currentSessionId,
    this.currentUserId,
    this.sessionStartTime,
  });

  String get statusText {
    switch (status) {
      case SlotStatus.available:
        return 'AVAILABLE';
      case SlotStatus.taken:
        return 'TAKEN';
      case SlotStatus.reserved:
        return 'RESERVED';
      case SlotStatus.guest:
        return 'GUEST';
      case SlotStatus.disabled:
        return 'DISABLED';
    }
  }

  Color get statusColor {
    switch (status) {
      case SlotStatus.available:
        return Colors.green;
      case SlotStatus.taken:
        return Colors.red;
      case SlotStatus.reserved:
        return Colors.blue;
      case SlotStatus.guest:
        return Colors.orange;
      case SlotStatus.disabled:
        return Colors.grey;
    }
  }

  factory ParkingSlot.fromMap(Map<String, dynamic> map, String id) {
    // Parse status from string or int
    int statusValue;
    if (map['status'] is String) {
      statusValue = int.parse(map['status']);
    } else {
      statusValue = map['status'] ?? 0;
    }

    // Parse type from string or int
    int typeValue;
    if (map['type'] is String) {
      typeValue = int.parse(map['type']);
    } else {
      typeValue = map['type'] ?? 0;
    }

    // Parse latitude and longitude from string or double
    double lat;
    if (map['latitude'] is String) {
      lat = double.parse(map['latitude']);
    } else {
      lat = (map['latitude'] ?? 0.0).toDouble();
    }

    double lng;
    if (map['longitude'] is String) {
      lng = double.parse(map['longitude']);
    } else {
      lng = (map['longitude'] ?? 0.0).toDouble();
    }

    return ParkingSlot(
      id: id,
      campus: map['campus'] ?? '',
      lotNumber: map['lotNumber'] ?? '',
      slotNumber: map['slotNumber'] ?? '',
      latitude: lat,
      longitude: lng,
      status: SlotStatus.values[statusValue],
      type: SlotType.values[typeValue],
      isUndercover: map['isUndercover'] == true || map['isUndercover'] == 'true',
      currentSessionId: map['currentSessionId'],
      currentUserId: map['currentUserId'],
      sessionStartTime: map['sessionStartTime']?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'campus': campus,
      'lotNumber': lotNumber,
      'slotNumber': slotNumber,
      'latitude': latitude.toString(),
      'longitude': longitude.toString(),
      'status': status.index.toString(),
      'type': type.index.toString(),
      'isUndercover': isUndercover,
      'currentSessionId': currentSessionId,
      'currentUserId': currentUserId,
      'sessionStartTime': sessionStartTime,
    };
  }
}