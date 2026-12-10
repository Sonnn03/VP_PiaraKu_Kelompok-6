import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:afl_3/core/models/expedition.dart';
import 'package:afl_3/core/models/pet.dart';
import 'package:afl_3/core/services/storage_service.dart';
import 'package:afl_3/features/expeditions/data/expedition_repository.dart';
import 'package:afl_3/features/expeditions/data/expedition_service.dart';
import 'package:afl_3/features/expeditions/domain/destination.dart';
import 'package:afl_3/features/expeditions/domain/pending_reward.dart';

class ExpeditionRepositoryImpl extends ChangeNotifier
    implements ExpeditionRepository {
  ExpeditionRepositoryImpl({
    required ExpeditionService service,
    required StorageService storage,
  })  : _service = service,
        _storage = storage;

  // Service disimpan sebagai field privat (NFR-ARS-05).
  final ExpeditionService _service;
  final StorageService _storage;

  static const String storageKey = 'expedition_state';

  List<Destination> _destinations = const [];
  List<Expedition> _running = const [];
  List<PendingReward> _pending = const [];
  int _claimedCount = 0;
  int _nextId = 1;

  @override
  List<Destination> get destinations => List.unmodifiable(_destinations);

  @override
  List<Expedition> get runningExpeditions => List.unmodifiable(_running);

  @override
  List<PendingReward> get pendingRewards => List.unmodifiable(_pending);

  @override
  int get claimedRewardCount => _claimedCount;

  @override
  bool isPetOnExpedition(String petId) => expeditionOf(petId) != null;

  @override
  bool isOnExpedition(String petId) => isPetOnExpedition(petId);

  @override
  int? getActiveExpeditionEndHour(String petId) => expeditionOf(petId)?.endHour;

  @override
  Expedition? expeditionOf(String petId) {
    for (final e in _running) {
      if (e.petId == petId) return e;
    }
    return null;
  }

  // ---------------------------------------------------------------- load/save

  @override
  Future<void> load() async {
    final raw = await _storage.getString(storageKey);
    if (raw == null) return;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      _running = [
        for (final e in json['running'] as List<dynamic>)
          Expedition.fromJson(e as Map<String, dynamic>),
      ];
      _pending = [
        for (final r in json['pending'] as List<dynamic>)
          PendingReward.fromJson(r as Map<String, dynamic>),
      ];
      _claimedCount = json['claimedCount'] as int;
      _nextId = json['nextId'] as int;
    } on Object {
      // Data rusak: mulai dari kosong daripada membuat aplikasi tidak bisa dibuka.
      _running = const [];
      _pending = const [];
      _claimedCount = 0;
      _nextId = 1;
    }
    notifyListeners();
  }

  Future<void> _save() async {
    await _storage.setString(
      storageKey,
      jsonEncode({
        'nextId': _nextId,
        'claimedCount': _claimedCount,
        'running': [for (final e in _running) e.toJson()],
        'pending': [for (final r in _pending) r.toJson()],
      }),
    );
  }

  String _newId(String prefix) => '$prefix-${_nextId++}';

  // ------------------------------------------------------------------ server

  @override
  Future<List<Destination>> fetchDestinations() async {
    final raw = await _service.fetchDestinations();
    // Data mentah (Map) dikonversi ke model domain di sini.
    _destinations = [for (final m in raw) _toDestination(m)];
    notifyListeners();
    return destinations;
  }

  @override
  Future<RewardResult> fetchReward(String destinationId) async {
    final raw = await _service.claimReward(destinationId);
    return RewardResult(
      coins: raw['coins'] as int,
      itemId: raw['item'] as String?,
    );
  }

  static Destination _toDestination(Map<String, dynamic> m) {
    return Destination(
      id: m['id'] as String,
      name: m['name'] as String,
      hours: m['hours'] as int,
      minEnergy: m['minEnergy'] as int,
      energyCost: m['energyCost'] as int,
      minStage: _stageFromId(m['minStage'] as String),
      coinMin: m['coinMin'] as int,
      coinMax: m['coinMax'] as int,
    );
  }

  static PetStage _stageFromId(String id) {
    switch (id) {
      case 'bayi':
        return PetStage.bayi;
      case 'remaja':
        return PetStage.remaja;
      case 'dewasa':
        return PetStage.dewasa;
    }
    throw FormatException('Tahap tidak dikenal dari server: $id');
  }

  // ------------------------------------------------------------- ekspedisi

  @override
  Future<Expedition> startExpedition({
    required String petId,
    required Destination destination,
    required int startHour,
  }) async {
    // FR-EKS-03: satu pet maksimal satu ekspedisi.
    if (isPetOnExpedition(petId)) {
      throw StateError('Pet $petId sudah berekspedisi');
    }
    final expedition = Expedition(
      id: _newId('exp'),
      petId: petId,
      destinationId: destination.id,
      destinationName: destination.name,
      startHour: startHour,
      // FR-EKS-02: jam selesai = jam mulai + durasi.
      endHour: startHour + destination.hours,
    );
    _running = [..._running, expedition];
    await _save();
    notifyListeners();
    return expedition;
  }

  @override
  Future<void> processFinishedExpeditions(int hour) async {
    final finished = _running.where((e) => e.endHour <= hour).toList();
    if (finished.isEmpty) return;
    _running = _running.where((e) => e.endHour > hour).toList();
    _pending = [
      ..._pending,
      for (final e in finished)
        PendingReward(
          id: _newId('rwd'),
          expeditionId: e.id,
          petId: e.petId,
          destinationId: e.destinationId,
          destinationName: e.destinationName,
        ),
    ];
    await _save();
    notifyListeners();
  }

  @override
  Future<void> completeClaim(String rewardId) async {
    final before = _pending.length;
    _pending = _pending.where((r) => r.id != rewardId).toList();
    if (_pending.length == before) return; // sudah tidak ada: jangan hitung dua kali
    _claimedCount += 1;
    await _save();
    notifyListeners();
  }
}