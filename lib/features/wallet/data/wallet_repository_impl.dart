import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../core/models/transaction.dart';
import '../../../core/services/storage_service.dart';
import '../domain/wallet_rules.dart';
import 'wallet_repository.dart';

class WalletRepositoryImpl extends ChangeNotifier implements WalletRepository {
  WalletRepositoryImpl(this._storage);

  static const String _storageKey = 'wallet_transactions';

  final StorageService _storage;
  List<Transaction> _transactions = const [];

  Future<void> load() async {
    final raw = _storage.read(_storageKey);
    if (raw == null) return;
    final decoded = jsonDecode(raw as String) as List<dynamic>;
    _transactions = List.unmodifiable(
      decoded.map((e) => Transaction.fromJson(e as Map<String, dynamic>)),
    );
    notifyListeners();
  }

  @override
  int get balance =>
      kInitialCoins + _transactions.fold<int>(0, (sum, t) => sum + t.amount);

  @override
  List<Transaction> get recentTransactions => _transactions.reversed
      .take(kRecentTransactionCount)
      .toList(growable: false);

  @override
  Future<void> addCoins(int amount, String description, int hour) async {
    await record(
      hour: hour,
      amount: amount,
      description: description,
    );
  }

  @override
  Future<void> deductCoins(int amount, String description, int hour) async {
    await record(
      hour: hour,
      amount: -amount,
      description: description,
    );
  }

  @override
  Future<bool> record({
    required int hour,
    required int amount,
    required String description,
  }) async {
    if (balance + amount < 0) return false;
    _transactions = List.unmodifiable([
      ..._transactions,
      Transaction(hour: hour, amount: amount, description: description),
    ]);
    notifyListeners();
    await _save();
    return true;
  }

  Future<void> _save() => _storage.setString(
        _storageKey,
        jsonEncode(_transactions.map((t) => t.toJson()).toList()),
      );
}