import 'package:flutter/foundation.dart';

import 'package:afl_3/core/models/transaction.dart';
import 'package:afl_3/features/pets/data/game_clock_repository.dart';
import 'package:afl_3/features/pets/data/pet_repository.dart';
import 'package:afl_3/features/wallet/data/wallet_repository.dart';

/// State untuk kerangka aplikasi: app bar (chip koin + "Jam n"), tab bawah,
/// dan apakah layar nama pertama (UI-01) perlu ditampilkan.
///
/// Koin dan jam dibaca langsung dari pemiliknya (NFR-ARS-07), jadi nilainya
/// selalu sama di semua layar tanpa restart (section 3.1, TC-24).
class AppShellViewModel extends ChangeNotifier {
  AppShellViewModel({
    required WalletRepository wallet,
    required GameClockRepository clock,
    required PetRepository pets,
  })  : _wallet = wallet,
        _clock = clock,
        _pets = pets {
    _wallet.addListener(notifyListeners);
    _clock.addListener(notifyListeners);
    _pets.addListener(notifyListeners);
  }

  final WalletRepository _wallet;
  final GameClockRepository _clock;
  final PetRepository _pets;

  int _tabIndex = 0;

  int get balance => _wallet.balance;
  int get currentHour => _clock.currentHour;
  List<Transaction> get recentTransactions => _wallet.recentTransactions;

  /// UI-01 tampil hanya saat aplikasi pertama kali dibuka.
  bool get needsFirstName => !_pets.hasInitializedFirstPet;

  int get tabIndex => _tabIndex;

  void selectTab(int index) {
    if (index == _tabIndex) return;
    _tabIndex = index;
    notifyListeners();
  }

  @override
  void dispose() {
    _wallet.removeListener(notifyListeners);
    _clock.removeListener(notifyListeners);
    _pets.removeListener(notifyListeners);
    super.dispose();
  }
}