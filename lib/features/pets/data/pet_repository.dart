import 'package:flutter/foundation.dart';

import '../../../core/models/pet.dart';
import '../domain/pet_rules.dart';

/// Kontrak repository untuk data peliharaan (maksimal [PetRules.maxPets] pet),
/// seleksi aktif, dan catatan vitamin harian.
/// NFR-ARS-06 & NFR-ARS-07: Satu pemilik tunggal untuk data peliharaan.
abstract class PetRepository extends ChangeNotifier {
  /// Daftar seluruh peliharaan yang dimiliki saat ini (0 hingga [PetRules.maxPets]).
  List<Pet> get pets;

  /// ID peliharaan yang sedang dipilih oleh pemain.
  String? get selectedPetId;

  /// Peliharaan yang sedang dipilih, atau null jika belum ada/kosong.
  Pet? get selectedPet;

  /// Menandakan apakah pemain sudah pernah menamai peliharaan pertama (UI-01).
  bool get hasInitializedFirstPet;

  /// Memuat data peliharaan dan catatan vitamin harian dari penyimpanan lokal.
  Future<void> load();

  /// Memilih peliharaan aktif berdasarkan [petId].
  void selectPet(String petId);

  /// Menambahkan peliharaan baru.
  Future<void> addPet(Pet pet);

  /// Memperbarui satu peliharaan berdasarkan id-nya.
  Future<void> updatePet(Pet pet, int i);

  /// Memperbarui seluruh daftar peliharaan sekaligus (mis. saat advance time).
  Future<void> replaceAllPets(List<Pet> updatedPets);

  /// Menghapus peliharaan berdasarkan [petId] (mis. saat kabur).
  Future<void> removePet(String petId);

  /// Mengecek apakah [petId] sudah minum Vitamin pada [day] tertentu.
  bool hasUsedVitaminOnDay(String petId, int day);

  /// Mencatat bahwa [petId] telah minum Vitamin pada [day] tertentu.
  Future<void> recordVitaminUsed(String petId, int day);

  Object? petById(String petId) {}
}
