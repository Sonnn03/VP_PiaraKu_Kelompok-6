import 'package:flutter/foundation.dart';

import '../../../core/models/transaction.dart';
import '../data/wallet_repository.dart';

class WalletViewModel extends ChangeNotifier {
  WalletViewModel({required WalletRepository wallet}) : _wallet = wallet {
    _wallet.addListener(_onWalletChanged);
  }

  final WalletRepository _wallet;

  int get balance => _wallet.balance;

  List<Transaction> get transactions => _wallet.recentTransactions;

  String amountLabel(Transaction transaction) {
    return transaction.amount > 0
        ? '+${transaction.amount}'
        : '${transaction.amount}';
  }

  void _onWalletChanged() => notifyListeners();

  @override
  void dispose() {
    _wallet.removeListener(_onWalletChanged);
    super.dispose();
  }
}