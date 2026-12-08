import 'package:flutter/material.dart';

import 'package:afl_3/app/app_shell_view_model.dart';

/// Kerangka utama (section 3.1): app bar dengan chip koin dan "Jam n",
/// serta bottom navigation dengan empat tab.
///
/// Layar tiap tab dikirim dari luar sebagai widget, jadi AppShell hanya
/// mengenal satu ViewModel: [AppShellViewModel] (NFR-ARS-02).
class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.viewModel,
    required this.petScreen,
    required this.shopScreen,
    required this.expeditionScreen,
    required this.achievementScreen,
    required this.walletScreenBuilder,
  });

  final AppShellViewModel viewModel;
  final Widget petScreen;
  final Widget shopScreen;
  final Widget expeditionScreen;
  final Widget achievementScreen;

  /// Layar Wallet (UI-04), dibuka saat chip koin diketuk.
  final WidgetBuilder walletScreenBuilder;

  static const List<String> _titles = [
    'Peliharaan',
    'Toko',
    'Ekspedisi',
    'Pencapaian',
  ];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final tabs = [petScreen, shopScreen, expeditionScreen, achievementScreen];
        return Scaffold(
          appBar: AppBar(
            title: Text(_titles[viewModel.tabIndex]),
            actions: [
              ActionChip(
                avatar: const Icon(Icons.monetization_on),
                label: Text('${viewModel.balance}'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: walletScreenBuilder),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Center(child: Text('Jam ${viewModel.currentHour}')),
              ),
            ],
          ),
          // Hanya tab aktif yang dibangun, jadi layar Toko dan Ekspedisi
          // memuat data dari server setiap kali tab dibuka (FR-TKO-01, FR-EKS-01).
          body: tabs[viewModel.tabIndex],
          bottomNavigationBar: NavigationBar(
            selectedIndex: viewModel.tabIndex,
            onDestinationSelected: viewModel.selectTab,
            destinations: const [
              NavigationDestination(icon: Icon(Icons.pets), label: 'Pets'),
              NavigationDestination(icon: Icon(Icons.storefront), label: 'Toko'),
              NavigationDestination(icon: Icon(Icons.explore), label: 'Ekspedisi'),
              NavigationDestination(
                icon: Icon(Icons.emoji_events),
                label: 'Pencapaian',
              ),
            ],
          ),
        );
      },
    );
  }
}

/// SEMENTARA: dipakai sampai ShopScreen (UI-03) milik Modul B selesai.
class ShopPlaceholder extends StatelessWidget {
  const ShopPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(child: Text('Toko belum tersedia'));
  }
}

/// SEMENTARA: dipakai sampai WalletScreen (UI-04) milik Modul B selesai.
/// Menampilkan saldo dan 20 transaksi terbaru dari [AppShellViewModel].
class WalletPlaceholder extends StatelessWidget {
  const WalletPlaceholder({super.key, required this.viewModel});

  final AppShellViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Dompet')),
      body: ListenableBuilder(
        listenable: viewModel,
        builder: (context, _) {
          final transactions = viewModel.recentTransactions;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Saldo: ${viewModel.balance} koin',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              if (transactions.isEmpty) const Text('Belum ada transaksi.'),
              for (final t in transactions)
                ListTile(
                  dense: true,
                  leading: Text('Jam ${t.hour}'),
                  title: Text(t.description),
                  trailing: Text(t.amount >= 0 ? '+${t.amount}' : '${t.amount}'),
                ),
            ],
          );
        },
      ),
    );
  }
}