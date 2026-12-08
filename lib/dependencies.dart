import 'package:afl_3/app/app_shell_view_model.dart';
import 'package:afl_3/core/services/storage_service.dart';
import 'package:afl_3/features/achievements/data/achievement_repository_impl.dart';
import 'package:afl_3/features/achievements/domain/achievement_tracker.dart';
import 'package:afl_3/features/achievements/ui/achievement_view_model.dart';
import 'package:afl_3/features/expeditions/data/expedition_repository_impl.dart';
import 'package:afl_3/features/expeditions/data/expedition_service.dart';
import 'package:afl_3/features/expeditions/domain/claim_reward_use_case.dart';
import 'package:afl_3/features/expeditions/domain/start_expedition_use_case.dart';
import 'package:afl_3/features/expeditions/ui/expedition_view_model.dart';
import 'package:afl_3/features/pets/data/game_clock_repository_impl.dart';
import 'package:afl_3/features/pets/data/pet_repository_impl.dart';
import 'package:afl_3/features/pets/domain/adopt_pet_use_case.dart';
import 'package:afl_3/features/pets/domain/advance_time_use_case.dart';
import 'package:afl_3/features/pets/domain/feed_pet_use_case.dart';
import 'package:afl_3/features/pets/ui/pet_view_model.dart';
import 'package:afl_3/features/shop/data/inventory_repository_impl.dart';
import 'package:afl_3/features/shop/domain/shop_rules.dart';
import 'package:afl_3/features/wallet/data/wallet_repository_impl.dart';

/// Satu-satunya tempat merakit semua dependensi (NFR-ARS-04).
/// Setiap repository dibuat TEPAT SATU KALI lalu dibagikan ke semua modul.
class Dependencies {
  Dependencies._({
    required this.appShellViewModel,
    required this.petViewModel,
    required this.expeditionViewModel,
    required this.achievementViewModel,
  });

  final AppShellViewModel appShellViewModel;
  final PetViewModel petViewModel;
  final ExpeditionViewModel expeditionViewModel;
  final AchievementViewModel achievementViewModel;

  static Future<Dependencies> create() async {
    final storage = await StorageService.create();

    // ---------------------------------------------------------- repositories
    final clockRepository = GameClockRepositoryImpl(storage);
    final petRepository = PetRepositoryImpl(storage);
    final walletRepository = WalletRepositoryImpl(storage);
    final inventoryRepository = InventoryRepositoryImpl(storage);
    final expeditionRepository = ExpeditionRepositoryImpl(
      service: ExpeditionService(),
      storage: storage,
    );
    final achievementRepository = AchievementRepositoryImpl(storage: storage);

    // Memulihkan state tersimpan (NFR-DAT-01).
    await clockRepository.load();
    await petRepository.load();
    await walletRepository.load();
    await inventoryRepository.load();
    await expeditionRepository.load();
    await achievementRepository.load();

    // --------------------------------------------------- Modul C: pencapaian
    final achievementTracker = AchievementTracker(
      achievements: achievementRepository,
      pets: petRepository,
      wallet: walletRepository,
      clock: clockRepository,
      expeditions: expeditionRepository,
    );
    await achievementTracker.evaluate();

    // ---------------------------------------------------- Modul A: use-case
    final advanceTimeUseCase = AdvanceTimeUseCase(
      petRepository: petRepository,
      clockRepository: clockRepository,
      walletRepository: walletRepository,
      expeditionRepository: expeditionRepository,
      achievementTracker: achievementTracker,
    );
    final feedPetUseCase = FeedPetUseCase(
      petRepository: petRepository,
      clockRepository: clockRepository,
      inventoryRepository: inventoryRepository,
      expeditionRepository: expeditionRepository,
      achievementTracker: achievementTracker,
    );
    final adoptPetUseCase = AdoptPetUseCase(
      petRepository: petRepository,
      clockRepository: clockRepository,
      walletRepository: walletRepository,
      achievementTracker: achievementTracker,
    );

    // ---------------------------------------------------- Modul C: use-case
    final startExpeditionUseCase = StartExpeditionUseCase(
      pets: petRepository,
      clock: clockRepository,
      expeditions: expeditionRepository,
    );
    final claimRewardUseCase = ClaimRewardUseCase(
      expeditions: expeditionRepository,
      wallet: walletRepository,
      inventory: inventoryRepository,
      clock: clockRepository,
      // 50% harga beli, dibulatkan ke bawah (aturan FR-TKO-04 milik Modul B).
      sellValueOf: (itemId) =>
          (findKnownItem(itemId)?.price ?? 0) * kSellPercent ~/ 100,
    );

    // ------------------------------------------------------------ ViewModels
    return Dependencies._(
      appShellViewModel: AppShellViewModel(
        wallet: walletRepository,
        clock: clockRepository,
        pets: petRepository,
      ),
      petViewModel: PetViewModel(
        petRepository: petRepository,
        clockRepository: clockRepository,
        inventoryRepository: inventoryRepository,
        walletRepository: walletRepository,
        expeditionRepository: expeditionRepository,
        achievementTracker: achievementTracker,
        advanceTimeUseCase: advanceTimeUseCase,
        feedPetUseCase: feedPetUseCase,
        adoptPetUseCase: adoptPetUseCase,
      ),
      expeditionViewModel: ExpeditionViewModel(
        expeditions: expeditionRepository,
        pets: petRepository,
        clock: clockRepository,
        startExpedition: startExpeditionUseCase,
        claimReward: claimRewardUseCase,
      ),
      achievementViewModel: AchievementViewModel(
        achievements: achievementRepository,
      ),
    );
  }
}