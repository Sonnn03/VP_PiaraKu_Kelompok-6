import '../../../core/models/pet_stage.dart';

/// Aturan dan konstanta permainan untuk Modul A (Pets & Time).
/// NFR-ARS-10: Setiap angka aturan didefinisikan sekali di sini.
/// Twist TW-01 (Greedy cat): Peliharaan di rumah bertambah Hunger +12/jam (bukan +10).
class PetRules {
  PetRules._();

  // Batas stat dan nama
  static const int minStat = 0;
  static const int maxStat = 100;
  static const int maxPets = 3;
  static const int minNameLength = 1;
  static const int maxNameLength = 12;

  // Stat awal peliharaan baru (S0 & adopsi)
  static const int initialHunger = 20;
  static const int initialHappiness = 80;
  static const int initialEnergy = 80;
  static const int initialAge = 0;
  static const int initialCp = 0;
  static const int initialSickHours = 0;

  // Ambang batas status turunan (FR / Section 3.3, dicek dari atas ke bawah)
  static const int sickHungerThreshold = 80;
  static const int sickHappinessThreshold = 10;
  static const int hungryHungerThreshold = 50;
  static const int tiredEnergyThreshold = 20;

  // Ambang batas tahap pertumbuhan turunan (Stage)
  static const int teenMinAgeHours = 24;
  static const int adultMinAgeHours = 72;
  static const int adultMinCp = 30;

  // Koin dari aksi Main berdasarkan Stage
  static const int playCoinsBaby = 3;
  static const int playCoinsTeen = 5;
  static const int playCoinsAdult = 8;

  // Waktu & uang saku (FR-WKT-01 s.d. FR-WKT-04)
  static const int hoursPerDay = 24;
  static const int allowanceIntervalHours = 24;
  static const int allowanceAmount = 20;
  static const String allowanceDescription = 'Uang saku';

  // Perubahan stat per jam (FR-WKT-03 & TW-01)
  // TW-01 Greedy cat: Hunger +12 per jam di rumah (sebelumnya +10).
  static const int hungerPerHourAtHome = 12;
  static const int happinessPerHourAtHome = -5;
  static const int energyPerHourAtHome = -5;

  static const int energyPerHourSleeping = 20;
  static const int hungerPerHourSleeping = 5;
  static const int happinessPerHourSleeping = 0;

  static const int hungerPerHourOnExpedition = 5;
  static const int agePerHour = 1;

  // Kabur karena sakit (FR-PET-09)
  static const int runawaySickHours = 24;

  // Aksi Main / Play (FR-PET-03)
  static const int playHappinessGain = 15;
  static const int playHappinessGainWithBola = 25;
  static const int playEnergyCost = 10;
  static const int playHungerGain = 5;
  static const int playCpGain = 1;
  static const int playMinEnergy = 15;
  static const String playTransactionDescription = 'Main';

  // Aksi Tidur / Sleep (FR-PET-04)
  static const int sleepDurationHours = 3;
  static const int sleepMaxEnergy = 90;

  // Aksi Beri Makan / Feed (FR-PET-05 & FR-PET-06)
  static const int feedFullHungerThreshold = 10;
  static const int biskuitHungerDelta = -15;
  static const int ikanBakarHungerDelta = -35;
  static const int obatHungerDelta = -30;
  static const int obatHappinessDelta = 30;
  static const int vitaminEnergyDelta = 40;
  static const int feedCpGain = 1;
  // TW-03, Biskuit ditolak kalau Happiness >= 90.
  static const int pickyEaterHappinessThreshold = 90;
  static const String msgPickyEater = 'Maunya Ikan Bakar';

  // ID item yang relevan dengan Modul A
  static const String itemIdBiskuit = 'biskuit';
  static const String itemIdIkanBakar = 'ikan';
  static const String itemIdObat = 'obat';
  static const String itemIdVitamin = 'vitamin';
  static const String itemIdBola = 'bola';

  // Aksi Adopsi / Adopt (FR-PET-07 & FR-PET-08)
  static const int adoptCost = 150;

  // Pesan penolakan & notifikasi dalam Bahasa Indonesia (sesuai SRS)
  static const String msgOnExpedition = 'Sedang berekspedisi';
  static const String msgSick = 'Sedang sakit';
  static const String msgTooTired = 'Terlalu lelah';
  static const String msgNotSleepy = 'Belum mengantuk';
  static const String msgOutOfStock = 'Barang habis';
  static const String msgSickGiveMedicineFirst = 'Sedang sakit, beri Obat dulu';
  static const String msgNotSick = 'Tidak sedang sakit';
  static const String msgStillFull = 'Masih kenyang';
  static const String msgAlreadyHadVitaminToday = 'Sudah minum vitamin hari ini';
  static const String msgMaxPets = 'Maksimal $maxPets peliharaan';
  static const String msgNeedTeenPet = 'Butuh peliharaan Remaja';
  static const String msgNotEnoughCoins = 'Koin tidak cukup';
  static const String msgInvalidPetName =
      'Nama peliharaan harus $minNameLength-$maxNameLength karakter';
  static const String msgDuplicatePetName = 'Nama peliharaan sudah digunakan';

  static String runawayMessage(String petName) =>
      '$petName kabur karena tidak dirawat';

  static String adoptDescription(String petName) => 'Adopsi $petName';

  static int clampStat(int value) {
    if (value < minStat) return minStat;
    if (value > maxStat) return maxStat;
    return value;
  }

  static int playCoinsForStage(PetStage stage) {
    switch (stage) {
      case PetStage.bayi:
        return playCoinsBaby;
      case PetStage.remaja:
        return playCoinsTeen;
      case PetStage.dewasa:
        return playCoinsAdult;
    }
  }

  static int dayForHour(int hour) => (hour ~/ hoursPerDay) + 1;
}
