import 'package:flutter/material.dart';

import '../calc.dart';
import '../models.dart';

const kGreen = Color(0xFF2E7D32);
const kRed = Color(0xFFC62828);

class TxTile extends StatelessWidget {
  final WalletTx tx;
  final VoidCallback? onLongPress;
  const TxTile({super.key, required this.tx, this.onLongPress});

  @override
  Widget build(BuildContext context) {
    final c = tx.isIncome ? kGreen : kRed;
    final d = tx.date;
    return ListTile(
      onLongPress: onLongPress,
      leading: Icon(tx.isIncome ? Icons.arrow_downward : Icons.arrow_upward,
          color: c),
      title: Text(tx.note?.isNotEmpty == true ? tx.note! : tx.category),
      subtitle: Text('${tx.category} • ${d.day}/${d.month}/${d.year}'),
      trailing: Text(
        '${tx.isIncome ? '+' : '-'}${money(tx.amount)}',
        style: TextStyle(color: c, fontWeight: FontWeight.bold),
      ),
    );
  }
}

/// Asks for a number; returns null if cancelled/invalid.
Future<double?> askAmount(BuildContext context,
    {required String title, String? hint, double? initial}) {
  final c = TextEditingController(
      text: initial == null ? '' : initial.round().toString());
  return showDialog<double>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: c,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(signed: true),
        decoration: InputDecoration(
            labelText: hint ?? 'Amount (TZS)',
            border: const OutlineInputBorder()),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(
          onPressed: () {
            final v = double.tryParse(c.text.replaceAll(',', '').trim());
            Navigator.pop(ctx, v);
          },
          child: const Text('OK'),
        ),
      ],
    ),
  );
}