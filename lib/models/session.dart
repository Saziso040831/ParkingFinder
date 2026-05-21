import 'package:cloud_firestore/cloud_firestore.dart';
enum SessionStatus {
  pending,   // QR/PIN validated, waiting for confirmation
  active,    // Timer running, slot marked taken
  overstay,  // Time limit exceeded
  ended,     // User or worker ended the session
  terminated,// Admin forced end
}

class ParkingSession {
  final String sessionId;
  final String slotId;
  final String userId;
  final String userEmail;
  final SessionStatus status;
  final DateTime startTime;
  DateTime? endTime;
  final int timeLimitMinutes;
  final String startedVia; // 'qr' or 'pin'

  ParkingSession({
    required this.sessionId,
    required this.slotId,
    required this.userId,
    required this.userEmail,
    required this.status,
    required this.startTime,
    this.endTime,
    required this.timeLimitMinutes,
    required this.startedVia,
  });

  bool get isOverstay {
    if (status != SessionStatus.active) return false;
    final duration = DateTime.now().difference(startTime);
    return duration.inMinutes > timeLimitMinutes;
  }

  int get minutesRemaining {
    if (status != SessionStatus.active) return 0;
    final elapsed = DateTime.now().difference(startTime).inMinutes;
    return (timeLimitMinutes - elapsed).clamp(0, timeLimitMinutes);
  }

  factory ParkingSession.fromMap(Map<String, dynamic> map, String id) {
    return ParkingSession(
      sessionId: id,
      slotId: map['slotId'] ?? '',
      userId: map['userId'] ?? '',
      userEmail: map['userEmail'] ?? '',
      status: SessionStatus.values[map['status'] ?? 1],
      startTime: (map['startTime'] as Timestamp).toDate(),
      endTime: (map['endTime'] as Timestamp?)?.toDate(),
      timeLimitMinutes: map['timeLimitMinutes'] ?? 120,
      startedVia: map['startedVia'] ?? 'qr',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'slotId': slotId,
      'userId': userId,
      'userEmail': userEmail,
      'status': status.index,
      'startTime': Timestamp.fromDate(startTime),
      'endTime': endTime != null ? Timestamp.fromDate(endTime!) : null,
      'timeLimitMinutes': timeLimitMinutes,
      'startedVia': startedVia,
    };
  }
}