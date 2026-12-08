import 'package:flutter/foundation.dart';

/// Kontrak repository untuk waktu simulasi permainan (Hour & Day).
/// NFR-ARS-06 & NFR-ARS-07: Satu pemilik tunggal untuk data jam permainan.
abstract class GameClockRepository extends ChangeNotifier {
  /// Jam simulasi saat ini (dimulai dari Hour 0).
  int get currentHour;

  /// Hari ke-n (Day 1 = Hour 0..23, Day 2 = Hour 24..47, dst.).
  int get currentDay;

  /// Memuat state jam dari penyimpanan lokal.
  Future<void> load();

  /// Memajukan jam simulasi sebanyak 1 jam dan menyimpannya.
  Future<void> advanceOneHour();
}
