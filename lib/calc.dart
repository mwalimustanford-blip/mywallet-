import 'models.dart';

/// 1234567 -> "1,234,567" (no decimals, TZS has no everyday cents).
String money(num v) {
  final neg = v < 0;
  final s = v.abs().round().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return '${neg ? '-' : ''}$b';
}

class SafeToSpendResult {
  final double perDay;
  final double balance;
  final double billsDue;
  final double incomeExpected;
  final double spentThisMonth;
  final double free; // balance minus unpaid bills (can be negative)
  final int daysLeft;

  const SafeToSpendResult({
    required this.perDay,
    required this.balance,
    required this.billsDue,
    required this.incomeExpected,
    required this.spentThisMonth,
    required this.free,
    required this.daysLeft,
  });

  bool get isShort => free < 0;
}

class SafeToSpend {
  /// Rules:
  ///  - Unpaid bills for this month are subtracted in full (even overdue ones).
  ///  - Expected income is NOT counted until you mark it received.
  ///  - [reserve] of what is left is held back as a safety cushion.
  ///  - The rest is split evenly over the days left, today included.
  static SafeToSpendResult compute({
    required double balance,
    required List<Bill> bills,
    required DateTime today,
    required double spentThisMonth,
    double reserve = 0.10,
  }) {
    final daysInMonth = DateTime(today.year, today.month + 1, 0).day;
    final daysLeft = daysInMonth - today.day + 1;

    var due = 0.0;
    var incoming = 0.0;
    for (final b in bills) {
      if (b.paidIn(today)) continue;
      if (b.isIncome) {
        incoming += b.amount;
      } else {
        due += b.amount;
      }
    }

    final free = balance - due;
    final usable = free > 0 ? free * (1 - reserve) : 0.0;
    final perDay = (usable / daysLeft).floorToDouble();

    return SafeToSpendResult(
      perDay: perDay,
      balance: balance,
      billsDue: due,
      incomeExpected: incoming,
      spentThisMonth: spentThisMonth,
      free: free,
      daysLeft: daysLeft,
    );
  }
}