import 'package:flutter/foundation.dart';

import 'package:afl_3/features/achievements/domain/achievement.dart';

/// Kontrak antar-modul (NFR-ARS-06) — pemilik data pencapaian (NFR-ARS-07).
abstract class AchievementRepository implements Listenable {
  /// Memuat state tersimpan (NFR-DAT-01).
  Future<void> load();

  /// Keenam pencapaian (terkunci atau terbuka) sesuai urutan tampil.
  List<Achievement> get achievements;

  bool isUnlocked(AchievementId id);

  /// Membuka pencapaian. Mengembalikan `true` hanya bila BARU terbuka;
  /// `false` bila sudah terbuka sebelumnya (setiap pencapaian maksimal sekali,
  /// FR-PCP-01). Cek-dan-tandai berlangsung tanpa jeda `await` di antaranya.
  Future<bool> unlock(AchievementId id, int hour);

  /// Mengalirkan pencapaian yang baru terbuka (untuk banner UI-07).
  Stream<Achievement> get unlockedEvents;
}