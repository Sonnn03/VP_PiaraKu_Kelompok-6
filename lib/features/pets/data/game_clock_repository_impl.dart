import '../../../core/services/storage_service.dart';
import '../domain/pet_rules.dart';
import 'game_clock_repository.dart';

/// Implementasi [GameClockRepository] yang menyimpan jam simulasi ke [StorageService].
class GameClockRepositoryImpl extends GameClockRepository {
  GameClockRepositoryImpl(this._storage);

  static const String _storageKeyHour = 'game_clock_hour';

  final StorageService _storage;
  int _currentHour = 0;

  @override
  int get currentHour => _currentHour;

  @override
  int get currentDay => PetRules.dayForHour(_currentHour);

  @override
  Future<void> load() async {
    _currentHour = await _storage.getInt(_storageKeyHour) ?? 0;
    notifyListeners();
  }

  @override
  Future<void> advanceOneHour() async {
    _currentHour += 1;
    await _storage.setInt(_storageKeyHour, _currentHour);
    notifyListeners();
  }
}
