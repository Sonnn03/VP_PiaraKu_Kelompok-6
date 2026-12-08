import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:afl_3/core/services/storage_service.dart';
import 'package:afl_3/features/achievements/data/achievement_repository.dart';
import 'package:afl_3/features/achievements/domain/achievement.dart';
import 'package:afl_3/features/achievements/domain/achievement_rules.dart';

class AchievementRepositoryImpl extends ChangeNotifier
    implements AchievementRepository {
  AchievementRepositoryImpl({required StorageService storage})
      : _storage = storage;

  final StorageService _storage;

  static const String storageKey = 'achievement_state';

  /// id -> jam terbuka. Hanya state ini yang disimpan; nama/hadiah berasal
  /// dari [AchievementRules].
  final Map<AchievementId, int> _unlockedAt = {};
  final StreamController<Achievement> _events =
      StreamController<Achievement>.broadcast();

  @override
  Stream<Achievement> get unlockedEvents => _events.stream;

  @override
  List<Achievement> get achievements => [
        for (final d in AchievementRules.definitions)
          d.copyWith(unlockedAtHour: _unlockedAt[d.id]),
      ];

  @override
  bool isUnlocked(AchievementId id) => _unlockedAt.containsKey(id);

  @override
  Future<void> load() async {
    final raw = await _storage.getString(storageKey);
    if (raw == null) return;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      _unlockedAt.clear();
      for (final entry in json.entries) {
        for (final id in AchievementId.values) {
          if (id.name == entry.key) _unlockedAt[id] = entry.value as int;
        }
      }
    } on Object {
      _unlockedAt.clear();
    }
    notifyListeners();
  }

  @override
  Future<bool> unlock(AchievementId id, int hour) async {
    if (_unlockedAt.containsKey(id)) return false;
    _unlockedAt[id] = hour; // ditandai SEBELUM await: tidak mungkin terbuka dua kali
    await _storage.setString(
      storageKey,
      jsonEncode({for (final e in _unlockedAt.entries) e.key.name: e.value}),
    );
    notifyListeners();
    _events.add(achievements.firstWhere((a) => a.id == id));
    return true;
  }

  @override
  void dispose() {
    _events.close();
    super.dispose();
  }
}