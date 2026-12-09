import 'package:flutter/material.dart';

import '../../../core/models/transaction.dart';
import 'wallet_view_model.dart';

class WalletScreen extends StatelessWidget {
  const WalletScreen({super.key, required this.viewModel});

  final WalletViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final textTheme = Theme.of(context).textTheme;
        final transactions = viewModel.transactions;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Saldo', style: textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      '${viewModel.balance} koin',
                      style: textTheme.headlineMedium,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('Transaksi terbaru', style: textTheme.titleLarge),
            const SizedBox(height: 8),
            if (transactions.isEmpty)
              const Text('Belum ada transaksi')
            else
              ...transactions.map(_buildTransactionTile),
          ],
        );
      },
    );
  }

  Widget _buildTransactionTile(Transaction transaction) {
    return Card(
      child: ListTile(
        leading: SizedBox(
          width: 56,
          child: Text('Jam ${transaction.hour}'),
        ),
        title: Text(transaction.description),
        trailing: Text(
          viewModel.amountLabel(transaction),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}