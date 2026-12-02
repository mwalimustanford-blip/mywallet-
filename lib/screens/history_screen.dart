import 'package:flutter/material.dart';

import '../calc.dart';
import '../store.dart';
import '../widgets/common.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  static const _months = [
    'January', 'February', 'March', 'April', 'May', 'June', 'July',
    'August', 'September', 'October', 'November', 'December',
  ];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: WalletStore.I,
      builder: (context, _) {
        final s = WalletStore.I;
        final m = s.viewMonth;
        return Scaffold(
          appBar: AppBar(
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                    onPressed: () => s.shiftMonth(-1),
                    icon: const Icon(Icons.chevron_left)),
                Text('${_months[m.month - 1]} ${m.year}'),
                IconButton(
                    onPressed: () => s.shiftMonth(1),
                    icon: const Icon(Icons.chevron_right)),
              ],
            ),
            centerTitle: true,
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                        child: _stat(context, 'In', s.viewIncome, kGreen)),
                    const SizedBox(width: 12),
                    Expanded(
                        child: _stat(context, 'Out', s.viewExpense, kRed)),
                  ],
                ),
              ),
              Expanded(
                child: s.viewTx.isEmpty
                    ? const Center(child: Text('Nothing this month'))
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 96),
                        itemCount: s.viewTx.length,
                        itemBuilder: (_, i) {
                          final t = s.viewTx[i];
                          return Dismissible(
                            key: ValueKey('tx${t.id}'),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              color: kRed,
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 20),
                              child: const Icon(Icons.delete,
                                  color: Colors.white),
                            ),
                            confirmDismiss: (_) => _confirm(context),
                            onDismissed: (_) => s.deleteTx(t.id!),
                            child: TxTile(tx: t),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _stat(BuildContext context, String label, double v, Color c) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.labelMedium),
            const SizedBox(height: 4),
            Text('TZS ${money(v)}',
                style: TextStyle(
                    color: c, fontWeight: FontWeight.bold, fontSize: 18)),
          ],
        ),
      ),
    );
  }

  Future<bool> _confirm(BuildContext context) async {
    final r = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this transaction?'),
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
    return r == true;
  }
}