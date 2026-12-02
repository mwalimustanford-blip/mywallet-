import 'package:flutter/material.dart';

import '../calc.dart';
import '../store.dart';
import '../widgets/common.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: WalletStore.I,
      builder: (context, _) {
        final s = WalletStore.I;
        final r = s.safe;
        return Scaffold(
          appBar: AppBar(title: const Text('MyWallet')),
          body: !s.loaded || r == null
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: s.load,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    children: [
                      if (!s.balanceSet) _setupCard(context),
                      _hero(context, r),
                      const SizedBox(height: 12),
                      _breakdown(context, r),
                      const SizedBox(height: 20),
                      Text('Recent',
                          style: Theme.of(context).textTheme.titleMedium),
                      if (s.recent.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(24),
                          child: Center(
                              child: Text('No transactions yet. Tap Add.')),
                        ),
                      ...s.recent.map((t) => TxTile(tx: t)),
                    ],
                  ),
                ),
        );
      },
    );
  }

  Widget _setupCard(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.tertiaryContainer,
      child: ListTile(
        leading: const Icon(Icons.flag_outlined),
        title: const Text('Set your starting balance'),
        subtitle: const Text(
            'How much money do you have right now (cash + mobile money)?'),
        onTap: () => _editBalance(context),
      ),
    );
  }

  Future<void> _editBalance(BuildContext context) async {
    final v = await askAmount(context,
        title: 'Current balance',
        hint: 'Total money you have now (TZS)',
        initial: WalletStore.I.balanceSet ? WalletStore.I.balance : null);
    if (v != null) await WalletStore.I.setCurrentBalance(v);
  }

  Widget _hero(BuildContext context, SafeToSpendResult r) {
    final ok = !r.isShort;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fg = ok ? kGreen : kRed;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
      decoration: BoxDecoration(
        color: dark
            ? fg.withValues(alpha: 0.18)
            : (ok ? Colors.green.shade50 : Colors.red.shade50),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Text('Safe to spend today',
              style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 6),
          FittedBox(
            child: Text(
              'TZS ${money(r.perDay)}',
              style: TextStyle(
                  fontSize: 44, fontWeight: FontWeight.bold, color: fg),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            ok
                ? '${r.daysLeft} days left this month'
                : 'Short by TZS ${money(-r.free)} after unpaid bills',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _breakdown(BuildContext context, SafeToSpendResult r) {
    Widget row(String l, String v, {VoidCallback? onTap, bool bold = false}) =>
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(l),
                Text(v,
                    style: TextStyle(
                        fontWeight: bold ? FontWeight.bold : null)),
              ],
            ),
          ),
        );
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          children: [
            row('Balance (tap to correct)', 'TZS ${money(r.balance)}',
                bold: true, onTap: () => _editBalance(context)),
            row('Unpaid bills this month', '- TZS ${money(r.billsDue)}'),
            row('Free after bills', 'TZS ${money(r.free)}'),
            row('Spent this month', 'TZS ${money(r.spentThisMonth)}'),
            if (r.incomeExpected > 0)
              row('Income still expected (not counted)',
                  'TZS ${money(r.incomeExpected)}'),
          ],
        ),
      ),
    );
  }
}