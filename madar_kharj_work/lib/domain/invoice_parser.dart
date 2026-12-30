class InvoiceDraft {
  const InvoiceDraft({
    required this.rawText,
    required this.suggestedTitle,
    required this.suggestedTotal,
    required this.amountCandidates,
  });

  final String rawText;
  final String suggestedTitle;
  final int? suggestedTotal;
  final List<int> amountCandidates;
}

class InvoiceParser {
  static String normalizeDigits(String input) {
    const fa = '۰۱۲۳۴۵۶۷۸۹';
    const ar = '٠١٢٣٤٥٦٧٨٩';
    var output = input;
    for (var i = 0; i < 10; i++) {
      output = output.replaceAll(fa[i], '$i').replaceAll(ar[i], '$i');
    }
    return output;
  }

  static int? _amountIn(String line) {
    final normalized = normalizeDigits(line);
    final matches = RegExp(r'(?<!\d)\d[\d,٬. ]{2,}\d(?!\d)|(?<!\d)\d{4,}(?!\d)')
        .allMatches(normalized);
    final values = <int>[];
    for (final match in matches) {
      final digits = match.group(0)!.replaceAll(RegExp(r'[^0-9]'), '');
      final value = int.tryParse(digits);
      if (value != null && value > 0) values.add(value);
    }
    if (values.isEmpty) return null;
    values.sort();
    return values.last;
  }

  static InvoiceDraft parse(String rawText) {
    final lines = rawText
        .split(RegExp(r'[\r\n]+'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
    final candidates = <int>[];
    for (final line in lines) {
      final amount = _amountIn(line);
      if (amount != null) candidates.add(amount);
    }

    const totalHints = [
      'total', 'grand total', 'amount due', 'net payable',
      'payable', 'جمع کل', 'مبلغ نهایی', 'قابل پرداخت', 'مبلغ پرداخت',
    ];
    int? total;
    for (final line in lines.reversed) {
      final normalized = normalizeDigits(line).toLowerCase();
      if (totalHints.any(normalized.contains)) {
        total = _amountIn(line);
        if (total != null) break;
      }
    }
    if (total == null && candidates.isNotEmpty) {
      candidates.sort();
      total = candidates.last;
    }

    final title = lines.isEmpty ? 'فاکتور' : lines.first.length > 48
        ? lines.first.substring(0, 48)
        : lines.first;
    return InvoiceDraft(
      rawText: rawText,
      suggestedTitle: title,
      suggestedTotal: total,
      amountCandidates: List.unmodifiable(candidates),
    );
  }
}
