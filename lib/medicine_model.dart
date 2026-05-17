class Medicine {
  final String id;
  final String name;
  final String dosage;
  final String time; // stored as "HH:mm"
  final String type; // e.g. "Pill", "Syrup", "Injection", "Inhaler"
  final String foodRule; // e.g. "Before Food", "After Food", "Anytime"
  final String? lastTakenDate; // e.g. "YYYY-MM-DD"

  Medicine({
    required this.id,
    required this.name,
    required this.dosage,
    required this.time,
    this.type = 'Pill',
    this.foodRule = 'Anytime',
    this.lastTakenDate,
  });

  // Create a copy with modified fields
  Medicine copyWith({
    String? id,
    String? name,
    String? dosage,
    String? time,
    String? type,
    String? foodRule,
    String? lastTakenDate,
  }) {
    return Medicine(
      id: id ?? this.id,
      name: name ?? this.name,
      dosage: dosage ?? this.dosage,
      time: time ?? this.time,
      type: type ?? this.type,
      foodRule: foodRule ?? this.foodRule,
      lastTakenDate: lastTakenDate ?? this.lastTakenDate,
    );
  }

  // Convert to Map for SharedPreferences storage
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'dosage': dosage,
      'time': time,
      'type': type,
      'foodRule': foodRule,
      'lastTakenDate': lastTakenDate,
    };
  }

  // Create Medicine from Map
  factory Medicine.fromMap(Map<String, dynamic> map) {
    return Medicine(
      id: map['id'],
      name: map['name'],
      dosage: map['dosage'],
      time: map['time'],
      type: map['type'] ?? 'Pill',
      foodRule: map['foodRule'] ?? 'Anytime',
      lastTakenDate: map['lastTakenDate'],
    );
  }
}
