import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../calc.dart';
import '../models.dart';
import '../store.dart';
import '../widgets/common.dart';

class BillsScreen extends StatelessWidget {
  const BillsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: WalletStore.I,
      builder: (context, _) {
        final bills = WalletStore.I.bills;
        final now = DateTime.now();
        return Scaffold(
          appBar: AppBar(title: const Text('Monthly bills & income')),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _add(context),
            icon: const Icon(Icons.add),
            label: const Text('New'),
          ),
          body: bills.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Text(
                      'Add rent, school fees, internet, salary...\n'
                      'Unpaid bills are reserved before Safe to Spend is calculated.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 96),
                  itemCount: bills.length,
                  itemBuilder: (_, i) {
                    final b = bills[i];
                    final paid = b.paidIn(now);
                    final c = b.isIncome ? kGreen : kRed;
                    return ListTile(
                      leading: Icon(
                        paid
                            ? Icons.check_circle
                            : (b.isIncome
                                ? Icons.south_west
                                : Icons.north_east),
                        color: paid ? Colors.grey : c,
                      ),
                      title: Text(b.name,
                          style: paid
                              ? const TextStyle(
                                  decoration: TextDecoration.lineThrough)
                              : null),
                      subtitle: Text(
                          'Day ${b.dayOfMonth} • ${b.isIncome ? 'income' : 'bill'}'
                          '${paid ? ' • done this month' : ''}'),
                      trailing: Text('TZS ${money(b.amount)}',
                          style: TextStyle(
                              color: paid ? Colors.grey : c,
                              fontWeight: FontWeight.bold)),
                      onTap: paid ? null : () => _markPaid(context, b),
                      onLongPress: () => _delete(context, b),
                    );
                  },
                ),
        );
      },
    );
  }

  Future<void> _markPaid(BuildContext context, Bill b) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(b.isIncome ? 'Mark as received?' : 'Mark as paid?'),
        content: Text(
            '${b.name}: TZS ${money(b.amount)}\nThis records a transaction today.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Yes')),
        ],
      ),
    );
    if (ok == true) await WalletStore.I.markBillPaid(b);
  }

  Future<void> _delete(BuildContext context, Bill b) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete "${b.name}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) await WalletStore.I.deleteBill(b.id!);
  }

  Future<void> _add(BuildContext context) async {
    final name = TextEditingController();
    final amount = TextEditingController();
    final day = TextEditingController(text: '1');
    var income = false;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('New monthly item'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('Bill')),
                    ButtonSegment(value: true, label: Text('Income')),
                  ],
                  selected: {income},
                  onSelectionChanged: (s) => setS(() => income = s.first),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: name,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                      labelText: 'Name', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amount,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[\d.,]'))
                  ],
                  decoration: const InputDecoration(
                      labelText: 'Amount (TZS)',
                      border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: day,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(2),
                  ],
                  decoration: const InputDecoration(
                      labelText: 'Day of month (1-31)',
                      border: OutlineInputBorder()),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Save')),
          ],
        ),
      ),
    );

    if (ok != true) return;
    final amt = double.tryParse(amount.text.replaceAll(',', '').trim());
    final d = int.tryParse(day.text);
    if (name.text.trim().isEmpty ||
        amt == null ||
        amt <= 0 ||
        d == null ||
        d < 1 ||
        d > 31) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Check name, amount and day (1-31)')));
      }
      return;
    }
    await WalletStore.I.addBill(Bill(
      name: name.text.trim(),
      amount: amt,
      dayOfMonth: d,
      isIncome: income,
    ));
  }
}