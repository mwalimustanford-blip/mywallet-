import 'package:flutter/foundation.dart';

import 'calc.dart';
import 'db.dart';
import 'models.dart';

/// Single source of truth for the UI. Call a mutator, it reloads everything.
class WalletStore extends ChangeNotifier {
  WalletStore._();
  static final WalletStore I = WalletStore._();

  bool loaded = false;
  bool balanceSet = false;
  double opening = 0;
  double balance = 0;
  List<Bill> bills = [];
  List<WalletTx> recent = [];
  List<WalletTx> viewTx = [];
  DateTime viewMonth = DateTime(DateTime.now().year, DateTime.now().month);
  SafeToSpendResult? safe;

  double get viewIncome =>
      viewTx.where((t) => t.isIncome).fold(0.0, (s, t) => s + t.amount);
  double get viewExpense =>
      viewTx.where((t) => !t.isIncome).fold(0.0, (s, t) => s + t.amount);

  Future<void> load() async {
    final now = DateTime.now();
    final openStr = await Db.getSetting('opening_balance');
    balanceSet = openStr != null;
    opening = double.tryParse(openStr ?? '') ?? 0;

    final inc = await Db.sumType(TxType.income);
    final exp = await Db.sumType(TxType.expense);
    balance = opening + inc - exp;

    bills = await Db.allBills();
    recent = await Db.recentTx(5);

    final spent = await Db.sumType(
      TxType.expense,
      start: DateTime(now.year, now.month),
      end: DateTime(now.year, now.month + 1),
    );
    safe = SafeToSpend.compute(
      balance: balance,
      bills: bills,
      today: now,
      spentThisMonth: spent,
    );

    await _loadView();
    loaded = true;
    notifyListeners();
  }

  Future<void> _loadView() async {
    viewTx = await Db.txBetween(
      viewMonth,
      DateTime(viewMonth.year, viewMonth.month + 1),
    );
  }

  Future<void> shiftMonth(int delta) async {
    viewMonth = DateTime(viewMonth.year, viewMonth.month + delta);
    await _loadView();
    notifyListeners();
  }

  Future<void> addTx(WalletTx t) async {
    await Db.insertTx(t);
    await load();
  }

  Future<void> deleteTx(int id) async {
    await Db.deleteTx(id);
    await load();
  }

  /// Sets the wallet so that [balance] equals [target] right now.
  Future<void> setCurrentBalance(double target) async {
    final net = (await Db.sumType(TxType.income)) -
        (await Db.sumType(TxType.expense));
    await Db.setSetting('opening_balance', (target - net).toString());
    await load();
  }

  Future<void> addBill(Bill b) async {
    await Db.insertBill(b);
    await load();
  }

  Future<void> deleteBill(int id) async {
    await Db.deleteBill(id);
    await load();
  }

  /// Marks a bill paid (or income received) this month and records the money.
  Future<void> markBillPaid(Bill b) async {
    final now = DateTime.now();
    await Db.insertTx(WalletTx(
      amount: b.amount,
      type: b.isIncome ? TxType.income : TxType.expense,
      category: b.isIncome ? 'Income' : 'Bills',
      note: b.name,
      date: now,
      source: TxSource.bill,
    ));
    await Db.markBillPaid(b.id!, ym(now));
    await load();
  }
}