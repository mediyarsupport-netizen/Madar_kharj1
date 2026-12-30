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
    this.currency = InvoiceCurrency.unknown,
    this.confidence = 0,
    this.warnings = const [],
  });

  final String rawText;
  final String suggestedTitle;
  final int? suggestedTotal;
  final int? subtotal;
  final int? tax;
  final int? discount;
  final List<int> amountCandidates;
  final List<InvoiceLineItem> lineItems;
  final InvoiceCurrency currency;
  final int confidence;
  final List<String> warnings;
}

enum InvoiceCurrency { toman, rial, unknown }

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
  static final _numberPattern = RegExp(
    r'(?<![\d])\d{1,3}(?:[,٬.]\d{3})+(?:[,.]\d{1,2})?(?!\d)|(?<![\d])\d{4,}(?!\d)|(?<![\d])\d+(?:[.,]\d{1,2})?(?!\d)',
  );

  static String normalizeDigits(String input) {
    const fa = '۰۱۲۳۴۵۶۷۸۹';
    const ar = '٠١٢٣٤٥٦٧٨٩';
    var output = input;
    for (var i = 0; i < 10; i++) {
      output = output.replaceAll(fa[i], '$i').replaceAll(ar[i], '$i');
    }
    return output
        .replaceAll('ي', 'ی')
        .replaceAll('ك', 'ک')
        .replaceAll('٬', ',')
        .replaceAll('٫', '.')
        .replaceAll('ـ', '');
  }

  static String _label(String value) =>
      normalizeDigits(value).toLowerCase().replaceAll('‌', ' ').replaceAll(RegExp(r'\s+'), ' ');

  static bool _hasAny(String line, List<String> hints) {
    final value = _label(line);
    return hints.any((hint) => value.contains(_label(hint)));
  }

  static int? _parseNumber(String raw) {
    var value = raw.replaceAll(' ', '');
    if (value.contains(',') && value.contains('.')) {
      // In mixed formats, the last separator is treated as the decimal mark.
      if (value.lastIndexOf(',') > value.lastIndexOf('.')) {
        value = value.replaceAll('.', '').replaceAll(',', '.');
      } else {
        value = value.replaceAll(',', '');
      }
    } else if (value.contains(',')) {
      final parts = value.split(',');
      value = parts.length == 2 && parts.last.length != 3
          ? '${parts.first}.${parts.last}'
          : value.replaceAll(',', '');
    } else if (value.contains('.')) {
      final parts = value.split('.');
      value = parts.length == 2 && parts.last.length == 3
          ? value.replaceAll('.', '')
          : '${parts.first}.${parts.last}';
    }
    final parsed = double.tryParse(value);
    if (parsed == null || !parsed.isFinite || parsed <= 0) return null;
    return parsed.round();
  }

  static List<int> _amountsIn(String line) {
    final normalized = normalizeDigits(line);
    return _numberPattern
        .allMatches(normalized)
        .map((m) => _parseNumber(m.group(0)!))
        .whereType<int>()
        .toList();
  }

  static final _discountHints = ['discount', 'تخفیف'];
  static final _taxHints = ['tax', 'vat', 'gst', 'مالیات', 'ارزش افزوده'];
  static final _subtotalHints = ['subtotal', 'sub total', 'جمع جزء', 'جمع اقلام', 'مجموع کالا'];
  static final _grandTotalHints = [
    'grand total', 'amount due', 'net payable', 'total payable',
    'قابل پرداخت', 'مبلغ نهایی', 'جمع کل', 'مبلغ پرداختی', 'خالص پرداختی',
  ];
  static final _genericTotalHints = ['total', 'مجموع', 'کل'];

  static InvoiceDraft parse(String rawText) {
    final lines = rawText
        .split(RegExp(r'[\r\n]+'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
    final candidates = <int>[];
    final items = <InvoiceLineItem>[];
    int? subtotal, tax, discount, explicitTotal;
    var rialEvidence = RegExp(r'ریال|rial|rials').allMatches(_label(rawText)).length;
    var tomanEvidence = RegExp(r'تومان|تومن|toman|tomans').allMatches(_label(rawText)).length;
    var explicitTotalFound = false;

    for (final line in lines) {
      final normalized = normalizeDigits(line);
      final label = _label(line);
      final values = _amountsIn(line);
      if (values.isEmpty) continue;

      final hasRial = RegExp(r'ریال|rial|rials').hasMatch(label);
      final hasToman = RegExp(r'تومان|تومن|تومانى|toman|tomans').hasMatch(label);
      if (hasRial) rialEvidence++;
      if (hasToman) tomanEvidence++;

      final amount = values.last;
      final labelledAmount = values.first;
      candidates.addAll(values);
      if (_hasAny(line, _discountHints)) {
        discount ??= labelledAmount;
        continue;
      }
      if (_hasAny(line, _taxHints)) {
        tax ??= labelledAmount;
        continue;
      }
      if (_hasAny(line, _subtotalHints)) {
        subtotal ??= labelledAmount;
        continue;
      }
      if (_hasAny(line, _grandTotalHints) ||
          (_hasAny(line, _genericTotalHints) && !_hasAny(line, _subtotalHints))) {
        explicitTotal = labelledAmount;
        explicitTotalFound = true;
        continue;
      }

      // Exclude likely identifiers and dates from item inference.
      if (RegExp(r'\b(?:تلفن|موبایل|کد|شناسه|شماره|فاکتور|تاریخ|کدملی|ملی)\b|invoice\s*(?:no|number)|phone|barcode')
          .hasMatch(label)) {
        continue;
      }
      final amountMatch = _numberPattern.allMatches(normalized).last;
      var description = normalized.substring(0, amountMatch.start).trim();
      var quantity = 1;
      final quantityMatch = RegExp(r'(?:^|\s)(\d{1,3})\s*$').firstMatch(description);
      if (quantityMatch != null) {
        quantity = int.tryParse(quantityMatch.group(1)!) ?? 1;
        description = description.substring(0, quantityMatch.start).trim();
      }
      description = description.replaceAll(RegExp(r'[:：|]+\s*$'), '').trim();
      if (description.length >= 2 && !RegExp(r'^\d+$').hasMatch(description)) {
        items.add(InvoiceLineItem(
          description: description,
          amount: amount,
          quantity: quantity > 0 ? quantity : 1,
        ));
      }
    }

    final currency = rialEvidence > tomanEvidence
        ? InvoiceCurrency.rial
        : tomanEvidence > rialEvidence
            ? InvoiceCurrency.toman
            : InvoiceCurrency.unknown;
    int? toToman(int? amount) {
      if (amount == null) return null;
      return currency == InvoiceCurrency.rial ? (amount / 10).round() : amount;
    }

    final normalizedCandidates = candidates.map((v) => toToman(v)!).toList();
    final normalizedItems = items.map((item) => InvoiceLineItem(
      description: item.description,
      quantity: item.quantity,
      amount: toToman(item.amount)!,
    )).toList();

    final title = lines.firstWhere(
      (line) => !_hasAny(line, ['فاکتور', 'invoice', 'تاریخ', 'date', 'شماره']),
      orElse: () => 'فاکتور',
    );
    final warnings = <String>[];
    if (!explicitTotalFound) warnings.add('جمع کل با برچسب مشخص پیدا نشد؛ مبلغ را دستی بررسی کن.');
    if (currency == InvoiceCurrency.unknown) warnings.add('واحد پول مشخص نیست؛ واحد مبلغ را بررسی کن.');
    if (rialEvidence > 0 && tomanEvidence > 0) warnings.add('واحدهای ریال و تومان هر دو دیده شدند؛ مبلغ نهایی را بررسی کن.');

    var confidence = 20;
    if (explicitTotalFound) confidence += 45;
    if (currency != InvoiceCurrency.unknown) confidence += 15;
    if (items.isNotEmpty) confidence += 10;
    if (lines.length >= 3) confidence += 10;
    if (warnings.isNotEmpty) confidence -= warnings.length * 8;
    confidence = confidence.clamp(0, 100).toInt();

    return InvoiceDraft(
      rawText: rawText,
      suggestedTitle: title.length > 48 ? title.substring(0, 48) : title,
      // Do not guess the payable amount from the largest number on the page.
      suggestedTotal: explicitTotalFound ? toToman(explicitTotal) : null,
      subtotal: toToman(subtotal),
      tax: toToman(tax),
      discount: toToman(discount),
      amountCandidates: List.unmodifiable(normalizedCandidates),
      lineItems: List.unmodifiable(normalizedItems),
      currency: currency,
      confidence: confidence,
      warnings: List.unmodifiable(warnings),
    );
  }
}
