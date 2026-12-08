import 'dart:convert';

import '../../../core/models/pet.dart';
import '../../../core/services/storage_service.dart';
import 'pet_repository.dart';

/// Implementasi [PetRepository] dengan persistensi via [StorageService].
class PetRepositoryImpl extends PetRepository {
  PetRepositoryImpl(this._storage);

  static const String _storageKeyPets = 'pets.list';
  static const String _storageKeySelectedPetId = 'pets.selectedId';
  static const String _storageKeyInitialized = 'pets.initialized';
  static const String _storageKeyVitaminDays = 'pets.vitaminDays';

  final StorageService _storage;

  List<Pet> _pets = [];
  String? _selectedPetId;
  bool _hasInitializedFirstPet = false;
  // Map<petId, lastDayVitaminUsed>
  Map<String, int> _vitaminLastDayByPet = {};

  @override
  List<Pet> get pets => List.unmodifiable(_pets);

  @override
  String? get selectedPetId => _selectedPetId;

  @override
  Pet? get selectedPet {
    if (_pets.isEmpty) return null;
    if (_selectedPetId != null) {
      for (final pet in _pets) {
        if (pet.id == _selectedPetId) return pet;
      }
    }
    return _pets.first;
  }

  @override
  bool get hasInitializedFirstPet => _hasInitializedFirstPet;

  @override
  Future<void> load() async {
    _hasInitializedFirstPet =
        await _storage.getBool(_storageKeyInitialized) ?? false;

    final petsJson = await _storage.getString(_storageKeyPets);
    if (petsJson != null && petsJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(petsJson) as List<dynamic>;
        _pets = decoded
            .map((e) => Pet.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        _pets = [];
      }
    } else {
      _pets = [];
    }

    _selectedPetId = await _storage.getString(_storageKeySelectedPetId);
    if (_selectedPetId == null ||
        !_pets.any((pet) => pet.id == _selectedPetId)) {
      _selectedPetId = _pets.isNotEmpty ? _pets.first.id : null;
    }

    final vitaminJson = await _storage.getString(_storageKeyVitaminDays);
    if (vitaminJson != null && vitaminJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(vitaminJson) as Map<String, dynamic>;
        _vitaminLastDayByPet = decoded.map(
          (key, value) => MapEntry(key, (value as num).toInt()),
        );
      } catch (_) {
        _vitaminLastDayByPet = {};
      }
    } else {
      _vitaminLastDayByPet = {};
    }

    notifyListeners();
  }

  @override
  void selectPet(String petId) {
    if (!_pets.any((pet) => pet.id == petId)) return;
    _selectedPetId = petId;
    _storage.setString(_storageKeySelectedPetId, petId);
    notifyListeners();
  }

  @override
  Future<void> addPet(Pet pet) async {
    _pets = [..._pets, pet];
    _hasInitializedFirstPet = true;
    _selectedPetId ??= pet.id;
    await _persistPets();
    await _storage.setBool(_storageKeyInitialized, true);
    await _storage.setString(_storageKeySelectedPetId, _selectedPetId!);
    notifyListeners();
  }

  @override
  Future<void> updatePet(Pet pet, int index) async {
    _pets = _pets.map((p) => p.id == pet.id ? pet : p).toList();
    await _persistPets();
    notifyListeners();
  }

  @override
  Future<void> replaceAllPets(List<Pet> updatedPets) async {
    _pets = List<Pet>.from(updatedPets);
    if (_pets.isEmpty) {
      _selectedPetId = null;
    } else if (_selectedPetId == null ||
        !_pets.any((p) => p.id == _selectedPetId)) {
      _selectedPetId = _pets.first.id;
    }
    await _persistPets();
    if (_selectedPetId != null) {
      await _storage.setString(_storageKeySelectedPetId, _selectedPetId!);
    } else {
      await _storage.remove(_storageKeySelectedPetId);
    }
    notifyListeners();
  }

  @override
  Future<void> removePet(String petId) async {
    _pets = _pets.where((p) => p.id != petId).toList();
    _vitaminLastDayByPet.remove(petId);
    if (_selectedPetId == petId) {
      _selectedPetId = _pets.isNotEmpty ? _pets.first.id : null;
    }
    await _persistPets();
    await _persistVitaminDays();
    if (_selectedPetId != null) {
      await _storage.setString(_storageKeySelectedPetId, _selectedPetId!);
    } else {
      await _storage.remove(_storageKeySelectedPetId);
    }
    notifyListeners();
  }

  @override
  bool hasUsedVitaminOnDay(String petId, int day) {
    return _vitaminLastDayByPet[petId] == day;
  }

  @override
  Future<void> recordVitaminUsed(String petId, int day) async {
    _vitaminLastDayByPet = {..._vitaminLastDayByPet, petId: day};
    await _persistVitaminDays();
    notifyListeners();
  }

  Future<void> _persistPets() async {
    final encoded = jsonEncode(_pets.map((p) => p.toJson()).toList());
    await _storage.setString(_storageKeyPets, encoded);
  }

  Future<void> _persistVitaminDays() async {
    final encoded = jsonEncode(_vitaminLastDayByPet);
    await _storage.setString(_storageKeyVitaminDays, encoded);
  }
}
