import 'dart:convert';

class WateringEntry {
  final String id;
  final DateTime date;
  final String? notes;
  final double? amountMl;

  WateringEntry({
    required this.id,
    required this.date,
    this.notes,
    this.amountMl,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.toIso8601String(),
        'notes': notes,
        'amountMl': amountMl,
      };

  factory WateringEntry.fromJson(Map<String, dynamic> json) => WateringEntry(
        id: json['id'] as String,
        date: DateTime.parse(json['date'] as String),
        notes: json['notes'] as String?,
        amountMl: (json['amountMl'] as num?)?.toDouble(),
      );
}

class CareSchedule {
  final int wateringIntervalDays;
  final String sunlight; // 'low', 'medium', 'high'
  final String humidity; // 'low', 'medium', 'high'
  final String? fertilizer;
  final int? fertilizerIntervalDays;

  CareSchedule({
    required this.wateringIntervalDays,
    required this.sunlight,
    required this.humidity,
    this.fertilizer,
    this.fertilizerIntervalDays,
  });

  Map<String, dynamic> toJson() => {
        'wateringIntervalDays': wateringIntervalDays,
        'sunlight': sunlight,
        'humidity': humidity,
        'fertilizer': fertilizer,
        'fertilizerIntervalDays': fertilizerIntervalDays,
      };

  factory CareSchedule.fromJson(Map<String, dynamic> json) => CareSchedule(
        wateringIntervalDays: json['wateringIntervalDays'] as int,
        sunlight: json['sunlight'] as String,
        humidity: json['humidity'] as String,
        fertilizer: json['fertilizer'] as String?,
        fertilizerIntervalDays: json['fertilizerIntervalDays'] as int?,
      );
}

class Plant {
  final String id;
  final String name;
  final String species;
  final String emoji;
  final String location;
  final CareSchedule careSchedule;
  final List<WateringEntry> wateringHistory;
  final DateTime dateAdded;

  Plant({
    required this.id,
    required this.name,
    required this.species,
    required this.emoji,
    required this.location,
    required this.careSchedule,
    required this.wateringHistory,
    required this.dateAdded,
  });

  DateTime? get lastWatered {
    if (wateringHistory.isEmpty) return null;
    final sorted = List<WateringEntry>.from(wateringHistory)
      ..sort((a, b) => b.date.compareTo(a.date));
    return sorted.first.date;
  }

  DateTime get nextWateringDate {
    final last = lastWatered ?? dateAdded;
    return last.add(Duration(days: careSchedule.wateringIntervalDays));
  }

  bool get needsWatering {
    return DateTime.now().isAfter(nextWateringDate) ||
        DateTime.now().difference(nextWateringDate).inHours.abs() < 12;
  }

  int get daysUntilNextWatering {
    final diff = nextWateringDate.difference(DateTime.now()).inDays;
    return diff;
  }

  double get healthScore {
    if (wateringHistory.isEmpty) return 0.5;
    final now = DateTime.now();
    final last = lastWatered!;
    final interval = careSchedule.wateringIntervalDays;
    final daysSinceWatered = now.difference(last).inDays;
    if (daysSinceWatered <= interval) {
      return 1.0;
    } else if (daysSinceWatered <= interval * 1.5) {
      return 0.7;
    } else if (daysSinceWatered <= interval * 2) {
      return 0.4;
    } else {
      return 0.2;
    }
  }

  Plant copyWith({
    String? name,
    String? species,
    String? emoji,
    String? location,
    CareSchedule? careSchedule,
    List<WateringEntry>? wateringHistory,
  }) {
    return Plant(
      id: id,
      name: name ?? this.name,
      species: species ?? this.species,
      emoji: emoji ?? this.emoji,
      location: location ?? this.location,
      careSchedule: careSchedule ?? this.careSchedule,
      wateringHistory: wateringHistory ?? this.wateringHistory,
      dateAdded: dateAdded,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'species': species,
        'emoji': emoji,
        'location': location,
        'careSchedule': careSchedule.toJson(),
        'wateringHistory':
            wateringHistory.map((e) => e.toJson()).toList(),
        'dateAdded': dateAdded.toIso8601String(),
      };

  factory Plant.fromJson(Map<String, dynamic> json) => Plant(
        id: json['id'] as String,
        name: json['name'] as String,
        species: json['species'] as String,
        emoji: json['emoji'] as String,
        location: json['location'] as String,
        careSchedule:
            CareSchedule.fromJson(json['careSchedule'] as Map<String, dynamic>),
        wateringHistory: (json['wateringHistory'] as List)
            .map((e) => WateringEntry.fromJson(e as Map<String, dynamic>))
            .toList(),
        dateAdded: DateTime.parse(json['dateAdded'] as String),
      );

  String toJsonString() => jsonEncode(toJson());
  factory Plant.fromJsonString(String s) =>
      Plant.fromJson(jsonDecode(s) as Map<String, dynamic>);
}
