import 'package:flutter/foundation.dart';

import 'package:afl_3/core/models/expedition.dart';
import 'package:afl_3/features/expeditions/domain/destination.dart';
import 'package:afl_3/features/expeditions/domain/pending_reward.dart';

/// Kontrak antar-modul (NFR-ARS-06) — pemilik data: ekspedisi, hadiah
/// tertunda, dan jumlah hadiah yang sudah diambil (NFR-ARS-07).
///
/// Modul lain (A: Pets & Time) hanya boleh memakai kelas abstrak ini.
/// Semua layar membaca dari sini dan ter-update otomatis lewat [Listenable].
abstract class ExpeditionRepository implements Listenable {
  /// Memuat state tersimpan (NFR-DAT-01). Dipanggil sekali saat aplikasi mulai.
  Future<void> load();

  /// Tujuan terakhir yang berhasil dimuat dari server (kosong bila belum).
  List<Destination> get destinations;

  List<Expedition> get runningExpeditions;
  List<PendingReward> get pendingRewards;

  /// Total hadiah ekspedisi yang berhasil diambil (untuk Penjelajah).
  int get claimedRewardCount;

  /// Dipakai Modul A: pet yang sedang berekspedisi tidak boleh diberi aksi
  /// (FR-PET-02) dan hanya mendapat Hunger +5 per jam (FR-WKT-03).
  bool isPetOnExpedition(String petId);

  /// Ekspedisi aktif milik pet, atau `null`.
  Expedition? expeditionOf(String petId);

  /// Jam selesai ekspedisi aktif milik pet (untuk "Ekspedisi sampai Jam n"
  /// di layar Pets, UI-02), atau `null` bila pet ada di rumah.
  int? getActiveExpeditionEndHour(String petId);

  /// Memanggil `ExpeditionService.fetchDestinations`. Melempar exception bila
  /// server gagal — ViewModel yang mengubahnya menjadi pesan (NFR-ARS-09).
  Future<List<Destination>> fetchDestinations();

  /// Mencatat ekspedisi baru (tidak menghubungi server — FR-EKS-02).
  Future<Expedition> startExpedition({
    required String petId,
    required Destination destination,
    required int startHour,
  });

  /// Dipanggil Modul A pada langkah (5) FR-WKT-02 setiap jam, SETELAH
  /// statistik jam itu diperbarui: semua ekspedisi dengan `endHour <= hour`
  /// selesai, pet kembali ke rumah, dan satu hadiah tertunda dibuat tiap
  /// ekspedisi (FR-EKS-04).
  Future<void> processFinishedExpeditions(int hour);

  /// Memanggil `ExpeditionService.claimReward`. Melempar exception bila gagal.
  Future<RewardResult> fetchReward(String destinationId);

  /// Menghapus hadiah tertunda dan menambah [claimedRewardCount] (satu
  /// langkah atomik) — hanya dipanggil setelah klaim benar-benar berhasil.
  Future<void> completeClaim(String rewardId);

  bool isOnExpedition(String petId) => isPetOnExpedition(petId);
}