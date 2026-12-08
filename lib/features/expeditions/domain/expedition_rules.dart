import 'package:afl_3/core/models/pet.dart';
import 'package:afl_3/features/expeditions/domain/destination.dart';

/// Aturan dan pesan Modul C bagian  (NFR-ARS-10).
abstract final class ExpeditionRules {
  // --- Pesan penolakan (FR-EKS-02) ---
  static const String onExpeditionMessage = 'Sedang berekspedisi';
  static const String mustBeHealthyMessage = 'Peliharaan harus sehat dulu';
  static const String notEnoughEnergyMessage = 'Energi kurang';

  // --- Pesan lain ---
  static const String claimFailedMessage = 'Gagal mengambil hadiah, coba lagi';
  static const String loadFailedMessage = 'Ekspedisi tidak bisa dibuka, coba lagi';
  static const String noPetMessage = 'Pilih peliharaan dulu';
  static const String busyMessage = 'Sedang diproses';
  static const String unexpectedErrorMessage = 'Terjadi kesalahan, coba lagi';
  static const String petNotFoundMessage = 'Peliharaan tidak ditemukan';
  static const String rewardNotFoundMessage = 'Hadiah tidak ditemukan';

  // --- Deskripsi transaksi (FR-EKS-05) ---
  static const String fullInventoryDescription = 'Hadiah (tas penuh)';
  static String rewardDescription(String destinationName) =>
      'Hadiah ekspedisi $destinationName';

  /// Nama barang yang bisa muncul sebagai hadiah (hanya untuk tampilan).
  static const Map<String, String> rewardItemNames = {
    'biskuit': 'Biskuit',
    'ikan': 'Ikan Bakar',
    'obat': 'Obat',
  };

  static String itemName(String itemId) => rewardItemNames[itemId] ?? itemId;

  static String stageLabel(PetStage stage) {
    switch (stage) {
      case PetStage.bayi:
        return 'Bayi';
      case PetStage.remaja:
        return 'Remaja';
      case PetStage.dewasa:
        return 'Dewasa';
    }
  }

  /// "Butuh tahap Remaja" / "Butuh tahap Dewasa".
  static String stageTooLowMessage(PetStage required) =>
      'Butuh tahap ${stageLabel(required)}';

  /// Memeriksa syarat berangkat sesuai dengan FR-EKS-02 dan berhenti di
  /// penolakan pertama. Mengembalikan pesan penolakan, atau `null` bila lolos.
  ///
  /// (1) sedang berekspedisi, (2) tahap kurang, (3) Sakit/Lapar,
  /// (4) energi kurang.
  static String? departureRejection({
    required Pet pet,
    required Destination destination,
    required bool isOnExpedition,
  }) {
    if (isOnExpedition) return onExpeditionMessage;
    if (pet.stage.index < destination.minStage.index) {
      return stageTooLowMessage(destination.minStage);
    }
    if (pet.status == PetStatus.sakit || pet.status == PetStatus.lapar) {
      return mustBeHealthyMessage;
    }
    if (pet.energy < destination.minEnergy) return notEnoughEnergyMessage;
    return null;
  }
}