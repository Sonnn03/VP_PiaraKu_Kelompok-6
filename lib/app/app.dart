import 'package:flutter/material.dart';

import 'package:afl_3/app/app_shell.dart';
import 'package:afl_3/dependencies.dart';
import 'package:afl_3/features/achievements/ui/achievement_banner.dart';
import 'package:afl_3/features/achievements/ui/achievement_screen.dart';
import 'package:afl_3/features/expeditions/ui/expedition_screen.dart';
import 'package:afl_3/features/pets/ui/first_name_screen.dart';
import 'package:afl_3/features/pets/ui/pet_screen.dart';

/// Root aplikasi PiaraKu.
class PiaraKuApp extends StatelessWidget {
  const PiaraKuApp({super.key, required this.dependencies});

  final Dependencies dependencies;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PiaraKu',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
      ),
      // UI-07: banner pencapaian dipasang di atas SEMUA layar (FR-PCP-03).
      builder: (context, child) => AchievementBannerHost(
        viewModel: dependencies.achievementViewModel,
        child: child ?? const SizedBox.shrink(),
      ),
      home: _RootPage(dependencies: dependencies),
    );
  }
}

/// Menampilkan UI-01 (nama pertama) saat pertama kali dibuka,
/// setelah itu kerangka utama dengan empat tab.
class _RootPage extends StatelessWidget {
  const _RootPage({required this.dependencies});

  final Dependencies dependencies;

  @override
  Widget build(BuildContext context) {
    final shell = dependencies.appShellViewModel;
    return ListenableBuilder(
      listenable: shell,
      builder: (context, _) {
        if (shell.needsFirstName) {
          return FirstNameScreen(viewModel: dependencies.petViewModel);
        }
        return AppShell(
          viewModel: shell,
          petScreen: PetScreen(viewModel: dependencies.petViewModel),
          // TODO(Bryan): ganti dengan ShopScreen setelah UI-03 selesai.
          shopScreen: const ShopPlaceholder(),
          expeditionScreen: ExpeditionScreen(
            viewModel: dependencies.expeditionViewModel,
          ),
          achievementScreen: AchievementScreen(
            viewModel: dependencies.achievementViewModel,
          ),
          // TODO(Bryan): ganti dengan WalletScreen setelah UI-04 selesai.
          walletScreenBuilder: (_) => WalletPlaceholder(viewModel: shell),
        );
      },
    );
  }
}