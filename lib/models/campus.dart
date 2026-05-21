import 'package:latlong2/latlong.dart';

enum CampusName {
  steveBiko,
  mlSultan,
  ritson,
  city,
  brickfield,
}

enum SlotCategory {
  student,    // P1-P30 (30 slots)
  disabled,   // P31-P40 (10 slots)
  reserved,   // P41-P50 (10 slots - no booking)
}

class SlotInfo {
  final String slotNumber;
  final SlotCategory category;
  bool isAvailable;
  String? currentBookerId;

  SlotInfo({
    required this.slotNumber,
    required this.category,
    this.isAvailable = true,
    this.currentBookerId,
  });
}

class Campus {
  final CampusName name;
  final String displayName;
  final String code;
  final List<SlotInfo> slots;
  final LatLng location;
  final double radius;

  Campus({
    required this.name,
    required this.displayName,
    required this.code,
    required this.slots,
    required this.location,
    required this.radius,
  });

  int get totalSlots => slots.length;
  int get studentSlots => slots.where((s) => s.category == SlotCategory.student).length;
  int get disabledSlots => slots.where((s) => s.category == SlotCategory.disabled).length;
  int get reservedSlots => slots.where((s) => s.category == SlotCategory.reserved).length;
  int get availableSlots => slots.where((s) => s.isAvailable).length;

  static List<Campus> getAllCampuses() {
    return [
      Campus(
        name: CampusName.steveBiko,
        displayName: 'Steve Biko Campus',
        code: 'SB',
        location: const LatLng(-29.853194, 31.005028),
        radius: 150,
        slots: _generateSlots(),
      ),
      Campus(
        name: CampusName.mlSultan,
        displayName: 'ML Sultan Campus',
        code: 'ML',
        location: const LatLng(-29.849972, 31.009472),
        radius: 120,
        slots: _generateSlots(),
      ),
      Campus(
        name: CampusName.ritson,
        displayName: 'Ritson Campus',
        code: 'RC',
        location: const LatLng(-29.852389, 31.007417),
        radius: 130,
        slots: _generateSlots(),
      ),
      Campus(
        name: CampusName.city,
        displayName: 'City Campus',
        code: 'CC',
        location: const LatLng(-29.861389, 31.010444),
        radius: 100,
        slots: _generateSlots(),
      ),
      Campus(
        name: CampusName.brickfield,
        displayName: 'Brickfield Campus',
        code: 'BF',
        location: const LatLng(-29.844139, 30.988167),
        radius: 100,
        slots: _generateSlots(),
      ),
    ];
  }

  static List<SlotInfo> _generateSlots() {
    final slots = <SlotInfo>[];
    
    for (int i = 1; i <= 30; i++) {
      slots.add(SlotInfo(
        slotNumber: 'P$i',
        category: SlotCategory.student,
      ));
    }
    
    for (int i = 31; i <= 40; i++) {
      slots.add(SlotInfo(
        slotNumber: 'P$i',
        category: SlotCategory.disabled,
      ));
    }
    
    for (int i = 41; i <= 50; i++) {
      slots.add(SlotInfo(
        slotNumber: 'P$i',
        category: SlotCategory.reserved,
        isAvailable: false,
      ));
    }
    
    return slots;
  }

  static SlotCategory getCategoryForUser(bool hasDisability, String userType) {
    if (hasDisability) return SlotCategory.disabled;
    return SlotCategory.student;
  }

  static List<String> getAllCampusNames() {
    return [
      'Steve Biko Campus',
      'ML Sultan Campus',
      'Ritson Campus',
      'City Campus',
      'Brickfield Campus',
    ];
  }

  static String getCampusCode(String campusName) {
    switch (campusName) {
      case 'Steve Biko Campus': return 'SB';
      case 'ML Sultan Campus': return 'ML';
      case 'Ritson Campus': return 'RC';
      case 'City Campus': return 'CC';
      case 'Brickfield Campus': return 'BF';
      default: return 'SB';
    }
  }
}