enum TxType { income, expense }

enum TxSource { sms, manual, bill }

/// "2026-12" style key for a month.
String ym(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}';

// Named WalletTx on purpose: sqflite exports its own `Transaction` class,
// which clashes with a model called Transaction.
class WalletTx {
  final int? id;
  final double amount;
  final TxType type;
  final String category;
  final String? note;
  final DateTime date;
  final TxSource source;
  final String? rawSms;

  const WalletTx({
    this.id,
    required this.amount,
    required this.type,
    required this.category,
    this.note,
    required this.date,
    required this.source,
    this.rawSms,
  });

  bool get isIncome => type == TxType.income;

  Map<String, Object?> toMap() => {
        'amount': amount,
        'type': type.name,
        'category': category,
        'note': note,
        'date': date.toIso8601String(),
        'source': source.name,
        'raw_sms': rawSms,
      };

  factory WalletTx.fromMap(Map<String, Object?> m) => WalletTx(
        id: m['id'] as int?,
        amount: (m['amount'] as num).toDouble(),
        type: TxType.values.byName(m['type'] as String),
        category: m['category'] as String,
        note: m['note'] as String?,
        date: DateTime.parse(m['date'] as String),
        source: TxSource.values.byName(m['source'] as String),
        rawSms: m['raw_sms'] as String?,
      );
}

/// A monthly recurring bill (money out) or expected income (money in).
class Bill {
  final int? id;
  final String name;
  final double amount;
  final int dayOfMonth;
  final bool isIncome;

  /// Month key (see [ym]) in which this was last marked paid/received.
  final String? lastPaid;

  const Bill({
    this.id,
    required this.name,
    required this.amount,
    required this.dayOfMonth,
    this.isIncome = false,
    this.lastPaid,
  });

  bool paidIn(DateTime d) => lastPaid == ym(d);

  Map<String, Object?> toMap() => {
        'name': name,
        'amount': amount,
        'day_of_month': dayOfMonth,
        'is_income': isIncome ? 1 : 0,
        'last_paid': lastPaid,
      };

  factory Bill.fromMap(Map<String, Object?> m) => Bill(
        id: m['id'] as int?,
        name: m['name'] as String,
        amount: (m['amount'] as num).toDouble(),
        dayOfMonth: m['day_of_month'] as int,
        isIncome: m['is_income'] == 1,
        lastPaid: m['last_paid'] as String?,
      );
}
