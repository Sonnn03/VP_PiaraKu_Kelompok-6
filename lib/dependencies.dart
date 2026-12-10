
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
import 'package:afl_3/features/shop/data/shop_repository_impl.dart';
import 'package:afl_3/features/shop/data/shop_service.dart';
import 'package:afl_3/features/shop/domain/shop_rules.dart';
import 'package:afl_3/features/shop/domain/buy_item_use_case.dart';
import 'package:afl_3/features/shop/domain/sell_item_use_case.dart';
import 'package:afl_3/features/shop/ui/shop_view_model.dart';

import 'package:afl_3/features/wallet/data/wallet_repository_impl.dart';
import 'package:afl_3/features/wallet/ui/wallet_view_model.dart';

/// Satu-satunya tempat merakit semua dependensi (NFR-ARS-04).
/// Setiap repository dibuat satu kali lalu dibagikan ke semua modul.
class Dependencies {
  Dependencies._({
    required this.appShellViewModel,
    required this.petViewModel,
    required this.expeditionViewModel,
    required this.achievementViewModel,
    required this.shopViewModel,
    required this.walletViewModel,
  });

  final AppShellViewModel appShellViewModel;
  final PetViewModel petViewModel;
  final ExpeditionViewModel expeditionViewModel;
  final AchievementViewModel achievementViewModel;
  final ShopViewModel shopViewModel;
  final WalletViewModel walletViewModel;

  static Future<Dependencies> create() async {
    final storage = await StorageService.create();

    // -------------------------- Repositories
    final clockRepository = GameClockRepositoryImpl(storage);
    final petRepository = PetRepositoryImpl(storage);
    final walletRepository = WalletRepositoryImpl(storage);
    final inventoryRepository = InventoryRepositoryImpl(storage);

    final expeditionRepository = ExpeditionRepositoryImpl(
      service: ExpeditionService(),
      storage: storage,
    );

    final achievementRepository = AchievementRepositoryImpl(
      storage: storage,
    );

    final shopRepository = ShopRepositoryImpl(ShopService());

    // -------------------------- Memulihkan data
    await clockRepository.load();
    await petRepository.load();
    await walletRepository.load();
    await inventoryRepository.load();
    await expeditionRepository.load();
    await achievementRepository.load();

    // -------------------------- Modul C: Achievement
    final achievementTracker = AchievementTracker(
      achievements: achievementRepository,
      pets: petRepository,
      wallet: walletRepository,
      clock: clockRepository,
      expeditions: expeditionRepository,
    );

    await achievementTracker.evaluate();

    // -------------------------- Modul A: Use Cases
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

    // -------------------------- Modul C: Use Cases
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
      sellValueOf: (itemId) =>
          (findKnownItem(itemId)?.price ?? 0) * kSellPercent ~/ 100,
    );

    // -------------------------- Modul B: Use Cases
    final buyItemUseCase = BuyItemUseCase(
      shop: shopRepository,
      wallet: walletRepository,
      inventory: inventoryRepository,
      clock: clockRepository,
    );

    final sellItemUseCase = SellItemUseCase(
      wallet: walletRepository,
      inventory: inventoryRepository,
      clock: clockRepository,
    );

    // -------------------------- ViewModels
    final shopViewModel = ShopViewModel(
      shop: shopRepository,
      inventory: inventoryRepository,
      buyItem: buyItemUseCase,
      sellItem: sellItemUseCase,
    );

    final walletViewModel = WalletViewModel(
      wallet: walletRepository,
    );

    // -------------------------- Mengembalikan Dependencies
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

      shopViewModel: shopViewModel,
      walletViewModel: walletViewModel,
    );
  }
}
