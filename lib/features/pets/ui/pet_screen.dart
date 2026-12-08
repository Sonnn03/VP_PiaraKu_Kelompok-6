import 'package:flutter/material.dart';

import '../../../core/models/action_result.dart';
import '../../../core/models/pet.dart';
import 'pet_view_model.dart';

/// UI-02: Layar utama Modul A untuk melihat dan merawat 1-3 peliharaan.
/// NFR-ARS-02: View hanya mengenal tepat satu ViewModel ([PetViewModel]).
class PetScreen extends StatelessWidget {
  const PetScreen({
    super.key,
    required this.viewModel,
  });

  final PetViewModel viewModel;

  void _showMessage(BuildContext context, String? message) {
    if (message == null || message.isEmpty) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _handleResult(
    BuildContext context,
    Future<ActionResult> Function() action,
  ) async {
    final result = await action();
    if (!context.mounted) return;
    if (!result.isSuccess || (result.message?.isNotEmpty ?? false)) {
      _showMessage(context, result.message);
    }
  }

  Future<void> _showFeedSheet(BuildContext context) async {
    final items = viewModel.feedableInventoryItems;
    await showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    'Pilih Item dari Inventaris',
                    style: Theme.of(sheetContext).textTheme.titleMedium,
                  ),
                ),
                const SizedBox(height: 8),
                ...items.map(
                  (entry) => ListTile(
                    title: Text(entry.name),
                    trailing: Text('x${entry.quantity}'),
                    onTap: () async {
                      Navigator.of(sheetContext).pop();
                      await _handleResult(
                        context,
                        () => viewModel.feed(entry.itemId),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showAdoptDialog(BuildContext context, {required bool isFree}) async {
    final controller = TextEditingController();
    final confirmed = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(isFree ? 'Adopsi Peliharaan Gratis' : 'Adopsi Peliharaan'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isFree
                    ? 'Adopsi peliharaan baru secara gratis.'
                    : 'Biaya adopsi: 150 koin (syarat minimal ada 1 peliharaan Remaja/Dewasa).',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                maxLength: 12,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Nama Peliharaan (1–12 karakter)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(controller.text),
              child: const Text('Adopsi'),
            ),
          ],
        );
      },
    );
    controller.dispose();

    if (confirmed == null || !context.mounted) return;
    await _handleResult(context, () => viewModel.adopt(confirmed));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final pets = viewModel.pets;
        final selectedPet = viewModel.selectedPet;

        if (pets.isEmpty || selectedPet == null) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.pets, size: 64),
                  const SizedBox(height: 12),
                  const Text(
                    'Tidak ada peliharaan saat ini.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: viewModel.isBusy
                        ? null
                        : () => _showAdoptDialog(context, isFree: true),
                    icon: const Icon(Icons.add),
                    label: const Text('Adopsi Gratis'),
                  ),
                ],
              ),
            ),
          );
        }

        final endHour = viewModel.expeditionEndHourFor(selectedPet.id);
        final isOnExpedition = endHour != null;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Pemilih peliharaan (1-3)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: pets.map((pet) {
                  final selected = pet.id == selectedPet.id;
                  return ChoiceChip(
                    label: Text(pet.name),
                    selected: selected,
                    onSelected: (_) => viewModel.selectPet(pet.id),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              // Kartu detail peliharaan terpilih
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              selectedPet.name,
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                          ),
                          _StatusChip(status: selectedPet.status),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Tahap: ${_stageLabel(selectedPet.stage)}  •  '
                        'Usia: ${selectedPet.age} jam  •  '
                        'CP: ${selectedPet.cp}',
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isOnExpedition
                            ? 'Aktivitas: Sedang ekspedisi sampai Jam $endHour'
                            : 'Aktivitas: Di rumah',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w500,
                            ),
                      ),
                      const SizedBox(height: 16),
                      _StatBar(
                        label: 'Lapar (Hunger)',
                        value: selectedPet.hunger,
                        color: Colors.orange,
                      ),
                      const SizedBox(height: 10),
                      _StatBar(
                        label: 'Senang (Happiness)',
                        value: selectedPet.happiness,
                        color: Colors.pink,
                      ),
                      const SizedBox(height: 10),
                      _StatBar(
                        label: 'Energi (Energy)',
                        value: selectedPet.energy,
                        color: Colors.teal,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Tombol aksi perawatan & waktu
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: viewModel.isBusy
                        ? null
                        : () => _showFeedSheet(context),
                    icon: const Icon(Icons.restaurant),
                    label: const Text('Beri Makan'),
                  ),
                  FilledButton.icon(
                    onPressed: viewModel.isBusy
                        ? null
                        : () => _handleResult(context, viewModel.play),
                    icon: const Icon(Icons.sports_esports),
                    label: const Text('Main'),
                  ),
                  FilledButton.icon(
                    onPressed: viewModel.isBusy
                        ? null
                        : () => _handleResult(context, viewModel.sleep),
                    icon: const Icon(Icons.bedtime),
                    label: const Text('Tidur (3 Jam)'),
                  ),
                  OutlinedButton.icon(
                    onPressed: viewModel.isBusy
                        ? null
                        : () => _handleResult(context, viewModel.skipOneHour),
                    icon: const Icon(Icons.fast_forward),
                    label: const Text('Lewati 1 Jam'),
                  ),
                  OutlinedButton.icon(
                    onPressed: viewModel.isBusy
                        ? null
                        : () => _showAdoptDialog(context, isFree: false),
                    icon: const Icon(Icons.add_circle_outline),
                    label: const Text('Adopsi'),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  static String _stageLabel(PetStage stage) {
    switch (stage) {
      case PetStage.bayi:
        return 'Bayi';
      case PetStage.remaja:
        return 'Remaja';
      case PetStage.dewasa:
        return 'Dewasa';
    }
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final PetStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      PetStatus.sakit => ('Sakit', Colors.red),
      PetStatus.lapar => ('Lapar', Colors.orange),
      PetStatus.lelah => ('Lelah', Colors.amber),
      PetStatus.sehat => ('Sehat', Colors.green),
    };

    return Chip(
      label: Text(
        label,
        style: const TextStyle(color: Colors.white),
      ),
      backgroundColor: color,
    );
  }
}

class _StatBar extends StatelessWidget {
  const _StatBar({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label),
            Text('$value / 100'),
          ],
        ),
        const SizedBox(height: 4),
        LinearProgressIndicator(
          value: value / 100,
          minHeight: 10,
          color: color,
          borderRadius: BorderRadius.circular(4),
        ),
      ],
    );
  }
}
