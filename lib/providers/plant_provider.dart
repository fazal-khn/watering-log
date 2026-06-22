import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../models/plant.dart';

class PlantProvider extends ChangeNotifier {
  List<Plant> _plants = [];
  final _uuid = const Uuid();
  bool _isLoaded = false;

  List<Plant> get plants => List.unmodifiable(_plants);
  bool get isLoaded => _isLoaded;

  List<Plant> get plantsNeedingWater =>
      _plants.where((p) => p.needsWatering).toList()
        ..sort((a, b) => a.daysUntilNextWatering.compareTo(b.daysUntilNextWatering));

  List<Plant> get plantsByHealth =>
      List<Plant>.from(_plants)..sort((a, b) => a.healthScore.compareTo(b.healthScore));

  List<Plant> get plantsByLocation {
    final sorted = List<Plant>.from(_plants);
    sorted.sort((a, b) => a.location.compareTo(b.location));
    return sorted;
  }

  Map<String, List<Plant>> get plantsByLocationMap {
    final map = <String, List<Plant>>{};
    for (final plant in _plants) {
      map.putIfAbsent(plant.location, () => []).add(plant);
    }
    return map;
  }

  int get totalPlantsCount => _plants.length;
  int get needsWaterCount => plantsNeedingWater.length;
  int get healthyCount => _plants.where((p) => p.healthScore >= 0.7).length;

  Future<void> loadPlants() async {
    final prefs = await SharedPreferences.getInstance();
    final plantsJson = prefs.getStringList('plants') ?? [];
    _plants = plantsJson.map((s) => Plant.fromJsonString(s)).toList();
    _isLoaded = true;
    notifyListeners();
  }

  Future<void> _savePlants() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      'plants',
      _plants.map((p) => p.toJsonString()).toList(),
    );
  }

  Future<void> addPlant({
    required String name,
    required String species,
    required String emoji,
    required String location,
    required CareSchedule careSchedule,
  }) async {
    final plant = Plant(
      id: _uuid.v4(),
      name: name,
      species: species,
      emoji: emoji,
      location: location,
      careSchedule: careSchedule,
      wateringHistory: [],
      dateAdded: DateTime.now(),
    );
    _plants.add(plant);
    await _savePlants();
    notifyListeners();
  }

  Future<void> addMultiplePlants(List<Plant> newPlants) async {
    _plants.addAll(newPlants);
    await _savePlants();
    notifyListeners();
  }

  Future<void> updatePlant(Plant updatedPlant) async {
    final index = _plants.indexWhere((p) => p.id == updatedPlant.id);
    if (index != -1) {
      _plants[index] = updatedPlant;
      await _savePlants();
      notifyListeners();
    }
  }

  Future<void> deletePlant(String id) async {
    _plants.removeWhere((p) => p.id == id);
    await _savePlants();
    notifyListeners();
  }

  Future<void> waterPlant(String plantId, {String? notes, double? amountMl}) async {
    final index = _plants.indexWhere((p) => p.id == plantId);
    if (index != -1) {
      final plant = _plants[index];
      final entry = WateringEntry(
        id: _uuid.v4(),
        date: DateTime.now(),
        notes: notes,
        amountMl: amountMl,
      );
      final updatedHistory = List<WateringEntry>.from(plant.wateringHistory)..add(entry);
      _plants[index] = plant.copyWith(wateringHistory: updatedHistory);
      await _savePlants();
      notifyListeners();
    }
  }

  Plant? getPlantById(String id) {
    try {
      return _plants.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  Future<void> clearAllPlants() async {
    _plants.clear();
    await _savePlants();
    notifyListeners();
  }
}
