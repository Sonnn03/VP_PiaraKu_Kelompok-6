import 'package:afl_3/features/achievements/domain/achievement.dart';

/// Nama, hadiah, dan ambang setiap pencapaian — didefinisikan di sini
/// (NFR-ARS-10). Mengubah satu aturan = mengubah satu baris.
abstract final class AchievementRules {
  //syarat
  static const int juraganBalance = 300;
  static const int familySize = 3;
  static const int claimedRewardsForExplorer = 3;

  /// id barang Obat (sama dengan id dari `ShopService`).
  static const String medicineItemId = 'obat';

  /// Deskripsi transaksi hadiah: "Pencapaian: <nama>" (FR-PCP-01).
  static String rewardDescription(String name) => 'Pencapaian: $name';

  /// Urutan daftar = urutan tampil.
  static const List<Achievement> definitions = [
    Achievement(
      id: AchievementId.sahabatPertama,
      name: 'Sahabat Pertama',
      description: 'Berhasil memberi makan peliharaan untuk pertama kali',
      reward: 10,
    ),
    Achievement(
      id: AchievementId.dokterHewan,
      name: 'Dokter Hewan',
      description: 'Beri Obat ke peliharaan yang Sakit hingga ia tidak sakit lagi',
      reward: 15,
    ),
    Achievement(
      id: AchievementId.penjelajah,
      name: 'Penjelajah',
      description: 'Ambil 3 hadiah ekspedisi',
      reward: 30,
    ),
    Achievement(
      id: AchievementId.keluargaBesar,
      name: 'Keluarga Besar',
      description: 'Miliki 3 peliharaan sekaligus',
      reward: 50,
    ),
    Achievement(
      id: AchievementId.tumbuhDewasa,
      name: 'Tumbuh Dewasa',
      description: 'Peliharaan mencapai tahap Dewasa untuk pertama kali',
      reward: 40,
    ),
    Achievement(
      id: AchievementId.juragan,
      name: 'Juragan',
      description: 'Saldo koin mencapai 300',
      reward: 20,
    ),
  ];

  static Achievement definitionOf(AchievementId id) =>
      definitions.firstWhere((d) => d.id == id);
}