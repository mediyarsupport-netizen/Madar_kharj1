class InvoiceDraft {
  const InvoiceDraft({
    required this.rawText,
    required this.suggestedTitle,
    required this.suggestedTotal,
    required this.amountCandidates,
    required this.lineItems,
    this.subtotal,
    this.tax,
    this.discount,
  });

  final String rawText;
  final String suggestedTitle;
  final int? suggestedTotal;
  final int? subtotal;
  final int? tax;
  final int? discount;
  final List<int> amountCandidates;
  final List<InvoiceLineItem> lineItems;
}

class InvoiceLineItem {
  const InvoiceLineItem({
    required this.description,
    required this.amount,
    this.quantity = 1,
  });

  final String description;
  final int amount;
  final int quantity;
}

class InvoiceParser {
  static final _amountPattern = RegExp(
    r'(?<!\\d)\\d{1,3}(?:[,٬.]\\d{3})+(?!\\d)|(?<!\\d)\\d{4,}(?!\\d)',
  );

  static String normalizeDigits(String input) {
    const fa = '۰۱۲۳۴۵۶۷۸۹';
    const ar = '٠١٢٣٤٥٦٧٨٩';
    var output = input;
    for (var i = 0; i < 10; i++) {
      output = output.replaceAll(fa[i], '$i').replaceAll(ar[i], '$i');
    }
    return output;
  }

  static String _normalizeLabel(String line) =>
      normalizeDigits(line).toLowerCase().replaceAll('ي', 'ی').replaceAll('ك', 'ک');

  static int? _amountIn(String line) {
    final normalized = normalizeDigits(line);
    final matches = _amountPattern.allMatches(normalized);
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

  static bool _hasAny(String line, List<String> hints) =>
      hints.any(_normalizeLabel(line).contains);

  static final _discountHints = [
    'discount', 'discount amount', 'تخفیف', 'مبلغ تخفیف',
  ];
  static final _taxHints = [
    'tax', 'vat', 'gst', 'مالیات', 'ارزش افزوده',
  ];
  static final _subtotalHints = [
    'subtotal', 'sub total', 'جمع جزء', 'جمع اقلام', 'مجموع کالا',
  ];
  static final _grandTotalHints = [
    'grand total', 'amount due', 'net payable', 'total payable',
    'قابل پرداخت', 'مبلغ نهایی', 'جمع کل', 'مبلغ پرداخت',
  ];
  static final _genericTotalHints = ['total', 'مجموع', 'کل'];

  static InvoiceDraft parse(String rawText) {
    final lines = rawText
        .split(RegExp(r'[\\r\\n]+'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
    final candidates = <int>[];
    final lineItems = <InvoiceLineItem>[];
    int? subtotal;
    int? tax;
    int? discount;
    int? explicitTotal;

    for (final line in lines) {
      final normalized = normalizeDigits(line);
      final matches = _amountPattern.allMatches(normalized).toList();
      final amount = _amountIn(line);
      if (amount == null || matches.isEmpty) continue;
      candidates.add(amount);

      if (_hasAny(line, _discountHints)) {
        discount ??= amount;
        continue;
      }
      if (_hasAny(line, _taxHints)) {
        tax ??= amount;
        continue;
      }
      if (_hasAny(line, _subtotalHints)) {
        subtotal ??= amount;
        continue;
      }
      if (_hasAny(line, _grandTotalHints) ||
          (_hasAny(line, _genericTotalHints) &&
              !_hasAny(line, _subtotalHints))) {
        explicitTotal = amount;
        continue;
      }

      var description = normalized.substring(0, matches.last.start).trim();
      var quantity = 1;
      final quantityMatch =
          RegExp(r'(?:^|\\s)(\\d{1,3})\\s*$').firstMatch(description);
      if (quantityMatch != null) {
        quantity = int.tryParse(quantityMatch.group(1)!) ?? 1;
        description = description.substring(0, quantityMatch.start).trim();
      }
      if (description.isNotEmpty) {
        lineItems.add(InvoiceLineItem(
          description: description,
          amount: amount,
          quantity: quantity > 0 ? quantity : 1,
        ));
      }
    }

    final title = lines.isEmpty
        ? 'فاکتور'
        : lines.first.length > 48
            ? lines.first.substring(0, 48)
            : lines.first;
    final fallbackCandidates = List<int>.from(candidates)..sort();
    return InvoiceDraft(
      rawText: rawText,
      suggestedTitle: title,
      suggestedTotal: explicitTotal ??
          (fallbackCandidates.isEmpty ? null : fallbackCandidates.last),
      subtotal: subtotal,
      tax: tax,
      discount: discount,
      amountCandidates: List.unmodifiable(candidates),
      lineItems: List.unmodifiable(lineItems),
    );
  }
}
