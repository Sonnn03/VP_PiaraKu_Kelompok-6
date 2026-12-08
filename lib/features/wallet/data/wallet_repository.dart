import 'package:flutter/foundation.dart';

import '../../../core/models/transaction.dart';

abstract class WalletRepository implements Listenable {
  int get balance;

  List<Transaction> get recentTransactions;

  Future<bool> record({
    required int hour,
    required int amount,
    required String description,
  });
}