/// Enam pencapaian (section 3.5). Urutan enum = urutan tampil di layar.
enum AchievementId {
  sahabatPertama,
  dokterHewan,
  penjelajah,
  keluargaBesar,
  tumbuhDewasa,
  juragan,
}

/// Satu pencapaian beserta statusnya. Immutable (NFR-ARS-11).
class Achievement {
  const Achievement({
    required this.id,
    required this.name,
    required this.description,
    required this.reward,
    this.unlockedAtHour,
  });

  final AchievementId id;
  final String name;
  final String description;

  /// Koin yang diberikan saat terbuka.
  final int reward;

  /// Jam saat terbuka; `null` berarti masih terkunci.
  final int? unlockedAtHour;

  bool get isUnlocked => unlockedAtHour != null;

  Achievement copyWith({
    AchievementId? id,
    String? name,
    String? description,
    int? reward,
    int? unlockedAtHour,
  }) {
    return Achievement(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      reward: reward ?? this.reward,
      unlockedAtHour: unlockedAtHour ?? this.unlockedAtHour,
    );
  }
}