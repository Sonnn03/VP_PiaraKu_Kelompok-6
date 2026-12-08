import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:afl_3/features/achievements/data/achievement_repository.dart';
import 'package:afl_3/features/achievements/domain/achievement.dart';

/// State untuk layar Pencapaian (UI-06) dan banner (UI-07).
class AchievementViewModel extends ChangeNotifier {
  AchievementViewModel({required AchievementRepository achievements})
      : _achievements = achievements {
    _achievements.addListener(notifyListeners);
    _subscription = _achievements.unlockedEvents.listen(_onUnlocked);
  }

  final AchievementRepository _achievements;
  late final StreamSubscription<Achievement> _subscription;

  // Antrian banner: bila dua pencapaian terbuka berdekatan, tampil bergantian.
  final List<Achievement> _bannerQueue = [];

  List<Achievement> get achievements => _achievements.achievements;

  /// Pencapaian yang sedang ditampilkan di banner, atau `null`.
  Achievement? get currentBanner =>
      _bannerQueue.isEmpty ? null : _bannerQueue.first;

  void dismissBanner() {
    if (_bannerQueue.isEmpty) return;
    _bannerQueue.removeAt(0);
    notifyListeners();
  }

  void _onUnlocked(Achievement achievement) {
    _bannerQueue.add(achievement);
    notifyListeners();
  }

  @override
  void dispose() {
    _achievements.removeListener(notifyListeners);
    _subscription.cancel();
    super.dispose();
  }
}