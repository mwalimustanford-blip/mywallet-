import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../calc.dart';
import '../db.dart';
import '../models.dart';
import '../sms_parser.dart';
import '../store.dart';

class AddSheet extends StatefulWidget {
  const AddSheet({super.key});

  @override
  State<AddSheet> createState() => _AddSheetState();
}

class _AddSheetState extends State<AddSheet> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  TxType _type = TxType.expense;
  String _category = 'General';

  static const _expenseCats = [
    'General', 'Food', 'Transport', 'Airtime/Data', 'Rent', 'School',
    'Health', 'Family', 'Business', 'Savings', 'Mobile Money Out',
  ];
  static const _incomeCats = [
    'Salary', 'Business', 'Gift', 'Mobile Money In', 'Other',
  ];

  List<String> get _cats =>
      _type == TxType.expense ? _expenseCats : _incomeCats;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  void _toast(String m) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(m)));
  }

  Future<void> _save() async {
    final amt = double.tryParse(_amount.text.replaceAll(',', '').trim());
    if (amt == null || amt <= 0) {
      _toast('Enter an amount');
      return;
    }
    final nav = Navigator.of(context);
    await WalletStore.I.addTx(WalletTx(
      amount: amt,
      type: _type,
      category: _category,
      note: _note.text.trim().isEmpty ? null : _note.text.trim(),
      date: DateTime.now(),
      source: TxSource.manual,
    ));
    nav.pop();
  }

  Future<void> _pasteSms() async {
    final data = await Clipboard.getData('text/plain');
    final text = data?.text;
    if (text == null || text.trim().isEmpty) {
      _toast('Clipboard is empty. Copy the SMS first.');
      return;
    }
    final tx = SmsParser().parse(text);
    if (tx == null) {
      _toast('No transaction found in the copied text');
      return;
    }
    if (await Db.smsExists(tx.rawSms!)) {
      _toast('This SMS was already added');
      return;
    }
    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add this transaction?'),
        content: Text(
            '${tx.isIncome ? 'Income' : 'Expense'}: TZS ${money(tx.amount)}'
            '${tx.note != null ? '\n${tx.note}' : ''}'
            '\n${tx.date.day}/${tx.date.month}/${tx.date.year}'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Add')),
        ],
      ),
    );
    if (ok != true) return;
    final nav = Navigator.of(context);
    await WalletStore.I.addTx(tx);
    nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SegmentedButton<TxType>(
              segments: const [
                ButtonSegment(value: TxType.expense, label: Text('Expense')),
                ButtonSegment(value: TxType.income, label: Text('Income')),
              ],
              selected: {_type},
              onSelectionChanged: (s) => setState(() {
                _type = s.first;
                _category = _cats.first;
              }),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _amount,
              autofocus: true,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
              ],
              decoration: const InputDecoration(
                labelText: 'Amount (TZS)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 8,
                children: _cats
                    .map((c) => ChoiceChip(
                          label: Text(c),
                          selected: _category == c,
                          onSelected: (_) => setState(() => _category = c),
                        ))
                    .toList(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _note,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Note (optional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pasteSms,
                    icon: const Icon(Icons.sms_outlined),
                    label: const Text('Paste SMS'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: _save,
                    child: const Text('Save'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
