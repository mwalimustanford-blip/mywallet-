import 'models.dart';

class SmsRule {
  final RegExp pattern;
  final TxType Function(RegExpMatch) typeOf;
  final int amountGroup;
  final int? noteGroup;
  final int? dateGroup;

  SmsRule({
    required this.pattern,
    required this.typeOf,
    required this.amountGroup,
    this.noteGroup,
    this.dateGroup,
  });
}

RegExp _re(String s) => RegExp(s, caseSensitive: false, dotAll: true);

const _amt = r'([\d,]+(?:\.\d{1,2})?)';
const _cur = r'(?:TZS|Tsh)';

class SmsParser {
  // Most specific rules first, generic fallback last.
  static final List<SmsRule> _rules = [
    // "You have received TZS 50,000 from JOHN DOE 0712345678 on 12/11/26"
    SmsRule(
      pattern: _re(
          r'You have received\s+' + _cur + r'\s*' + _amt +
              r'\s+from\s+(.+?)\s+(\d{9,12})\s+on\s+(\d{1,2}/\d{1,2}/\d{2,4})'),
      typeOf: (_) => TxType.income,
      amountGroup: 1,
      noteGroup: 2,
      dateGroup: 4,
    ),
    // "You have sent TZS 20,000 to JANE SMITH 0712345678 on 12/11/26"
    SmsRule(
      pattern: _re(
          r'You have sent\s+' + _cur + r'\s*' + _amt +
              r'\s+to\s+(.+?)\s+(\d{9,12})\s+on\s+(\d{1,2}/\d{1,2}/\d{2,4})'),
      typeOf: (_) => TxType.expense,
      amountGroup: 1,
      noteGroup: 2,
      dateGroup: 4,
    ),
    // "Umepokea TZS 30,000 kutoka kwa JOHN 0712345678"
    SmsRule(
      pattern: _re(r'Umepokea\s+' + _cur + r'\s*' + _amt +
          r'\s+kutoka\s+(?:kwa\s+)?(.+?)\s+(\d{9,12})'),
      typeOf: (_) => TxType.income,
      amountGroup: 1,
      noteGroup: 2,
    ),
    // "Umetuma TZS 10,000 kwa JANE 0712345678"
    SmsRule(
      pattern: _re(r'Umetuma\s+' + _cur + r'\s*' + _amt +
          r'\s+kwa\s+(.+?)\s+(\d{9,12})'),
      typeOf: (_) => TxType.expense,
      amountGroup: 1,
      noteGroup: 2,
    ),
    // "You have received TZS 5,000 from 0712345678" (no date)
    SmsRule(
      pattern: _re(r'You have received\s+' + _cur + r'\s*' + _amt +
          r'\s+from\s+(\d{9,12})'),
      typeOf: (_) => TxType.income,
      amountGroup: 1,
      noteGroup: 2,
    ),
    // Generic fallback: keyword ... currency amount. Direction from keyword.
    SmsRule(
      pattern: _re(
          r'\b(received|umepokea|deposit(?:ed)?|sent|umetuma|withdr[ae]w\w*|paid|umelipa)\b.*?' +
              _cur +
              r'\s*' +
              _amt),
      typeOf: (m) {
        final k = m.group(1)!.toLowerCase();
        final incoming =
            k == 'received' || k == 'umepokea' || k.startsWith('deposit');
        return incoming ? TxType.income : TxType.expense;
      },
      amountGroup: 2,
    ),
  ];

  /// Returns null when the text does not look like a transaction message.
  WalletTx? parse(String sms, {DateTime? now}) {
    final text = sms.trim();
    if (text.isEmpty) return null;
    for (final rule in _rules) {
      final m = rule.pattern.firstMatch(text);
      if (m == null) continue;
      final amount = double.tryParse((m.group(rule.amountGroup) ?? '')
          .replaceAll(',', ''));
      if (amount == null || amount <= 0) continue;
      final type = rule.typeOf(m);
      final date = (rule.dateGroup != null
              ? _parseDate(m.group(rule.dateGroup!))
              : null) ??
          (now ?? DateTime.now());
      return WalletTx(
        amount: amount,
        type: type,
        category: type == TxType.income ? 'Mobile Money In' : 'Mobile Money Out',
        note: rule.noteGroup == null ? null : m.group(rule.noteGroup!)?.trim(),
        date: date,
        source: TxSource.sms,
        rawSms: text,
      );
    }
    return null;
  }

  static DateTime? _parseDate(String? s) {
    if (s == null) return null;
    final p = s.split('/');
    if (p.length != 3) return null;
    final d = int.tryParse(p[0]);
    final mo = int.tryParse(p[1]);
    var y = int.tryParse(p[2]);
    if (d == null || mo == null || y == null) return null;
    if (y < 100) y += 2000;
    if (mo < 1 || mo > 12 || d < 1 || d > 31) return null;
    return DateTime(y, mo, d);
  }
}
