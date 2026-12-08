import 'package:flutter/material.dart';

import 'package:afl_3/core/models/action_result.dart';
import 'package:afl_3/features/expeditions/domain/destination.dart';
import 'package:afl_3/features/expeditions/domain/expedition_rules.dart';
import 'package:afl_3/features/expeditions/ui/expedition_view_model.dart';

/// UI-05 — tujuan dari server, pilih pet + Berangkat, daftar ekspedisi
/// berjalan (sisa jam), dan daftar hadiah menunggu dengan tombol Ambil.
class ExpeditionScreen extends StatefulWidget {
  const ExpeditionScreen({super.key, required this.viewModel});

  final ExpeditionViewModel viewModel;

  @override
  State<ExpeditionScreen> createState() => _ExpeditionScreenState();
}

class _ExpeditionScreenState extends State<ExpeditionScreen> {
  @override
  void initState() {
    super.initState();
    // FR-EKS-01: muat tujuan saat layar dibuka. Ditunda ke setelah frame
    // pertama supaya notifyListeners tidak terjadi di tengah build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.viewModel.loadDestinations();
    });
  }

  void _showResult(ActionResult result) {
    final message = result.message;
    if (message == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _depart(Destination destination) async {
    final result = await widget.viewModel.depart(destination);
    if (!mounted) return;
    _showResult(result);
  }

  Future<void> _claim(String rewardId) async {
    final result = await widget.viewModel.claim(rewardId);
    if (!mounted) return;
    _showResult(result);
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    return Scaffold(
      body: ListenableBuilder(
        listenable: vm,
        builder: (context, _) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const _SectionTitle('Pilih peliharaan'),
              _buildPetSelector(),
              const SizedBox(height: 16),
              const _SectionTitle('Tujuan ekspedisi'),
              _buildDestinations(),
              const SizedBox(height: 16),
              const _SectionTitle('Ekspedisi berjalan'),
              _buildRunning(),
              const SizedBox(height: 16),
              const _SectionTitle('Hadiah menunggu'),
              _buildPendingRewards(),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPetSelector() {
    final vm = widget.viewModel;
    final pets = vm.pets;
    if (pets.isEmpty) {
      return const Text('Belum ada peliharaan.');
    }
    final selected = vm.selectedPet;
    return Wrap(
      spacing: 8,
      children: [
        for (final pet in pets)
          ChoiceChip(
            label: Text('${pet.name} (${ExpeditionRules.stageLabel(pet.stage)})'),
            selected: selected != null && selected.id == pet.id,
            onSelected: (_) => vm.selectPet(pet.id),
          ),
      ],
    );
  }

  Widget _buildDestinations() {
    final vm = widget.viewModel;
    switch (vm.loadState) {
      case ExpeditionLoadState.loading:
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 24),
          child: Center(child: CircularProgressIndicator()),
        );
      case ExpeditionLoadState.error:
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(vm.errorMessage ?? ExpeditionRules.loadFailedMessage),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: vm.loadDestinations,
                  child: const Text('Coba lagi'),
                ),
              ],
            ),
          ),
        );
      case ExpeditionLoadState.ready:
        return Column(
          children: [
            for (final destination in vm.destinations)
              _DestinationCard(
                destination: destination,
                canDepart: vm.selectedPet != null && !vm.isDeparting,
                onDepart: () => _depart(destination),
              ),
          ],
        );
    }
  }

  Widget _buildRunning() {
    final items = widget.viewModel.runningExpeditions;
    if (items.isEmpty) return const Text('Belum ada ekspedisi berjalan.');
    return Column(
      children: [
        for (final item in items)
          Card(
            child: ListTile(
              leading: const Icon(Icons.directions_walk),
              title: Text('${item.petName} → ${item.destinationName}'),
              subtitle: Text('${item.hoursRemaining} jam lagi'),
            ),
          ),
      ],
    );
  }

  Widget _buildPendingRewards() {
    final vm = widget.viewModel;
    final items = vm.pendingRewards;
    if (items.isEmpty) return const Text('Belum ada hadiah.');
    return Column(
      children: [
        for (final item in items)
          Card(
            child: ListTile(
              leading: const Icon(Icons.card_giftcard),
              title: Text('Hadiah ${item.destinationName}'),
              subtitle: Text('Dari ${item.petName}'),
              trailing: FilledButton(
                onPressed: vm.isClaiming(item.id) ? null : () => _claim(item.id),
                child: vm.isClaiming(item.id)
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Ambil'),
              ),
            ),
          ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text, style: Theme.of(context).textTheme.titleMedium),
    );
  }
}

class _DestinationCard extends StatelessWidget {
  const _DestinationCard({
    required this.destination,
    required this.canDepart,
    required this.onDepart,
  });

  final Destination destination;
  final bool canDepart;
  final VoidCallback onDepart;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        isThreeLine: true,
        title: Text(destination.name),
        subtitle: Text(
          'Durasi ${destination.hours} jam • Min. tahap '
          '${ExpeditionRules.stageLabel(destination.minStage)}\n'
          'Min. energi ${destination.minEnergy} • Biaya energi '
          '${destination.energyCost} • Koin ${destination.coinMin}–${destination.coinMax}',
        ),
        trailing: FilledButton(
          onPressed: canDepart ? onDepart : null,
          child: const Text('Berangkat'),
        ),
      ),
    );
  }
}