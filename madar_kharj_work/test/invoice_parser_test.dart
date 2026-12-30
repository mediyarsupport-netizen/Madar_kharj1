import 'package:flutter_test/flutter_test.dart';
import 'package:madar_kharj/domain/invoice_parser.dart';

void main() {
  group('InvoiceParser', () {
    test('normalizes Persian and Arabic digits and Persian letter variants', () {
      expect(InvoiceParser.normalizeDigits('۱۲۳٤۵ ي ك'), '12345 ی ک');
    });

    test('prefers an explicitly labelled total and parses line quantities', () {
      final draft = InvoiceParser.parse('Cafe\nCoffee 2 120,000\nCake 1 80,000\nGrand Total 200,000 Toman');
      expect(draft.suggestedTitle, 'Cafe');
      expect(draft.suggestedTotal, 200000);
      expect(draft.currency, InvoiceCurrency.toman);
      expect(draft.lineItems.first.description, 'Coffee');
      expect(draft.lineItems.first.quantity, 2);
      expect(draft.lineItems.first.amount, 120000);
      expect(draft.lineItems.length, 2);
    });

    test('extracts tax, discount and subtotal without treating them as items', () {
      final draft = InvoiceParser.parse(
        'Cafe\nCoffee 120,000\nSubtotal 120,000\nVAT 12,000\nDiscount 5,000\nGrand Total 127,000',
      );
      expect(draft.subtotal, 120000);
      expect(draft.tax, 12000);
      expect(draft.discount, 5000);
      expect(draft.suggestedTotal, 127000);
      expect(draft.lineItems.length, 1);
    });

    test('recognizes Persian summary labels and converts rial to toman', () {
      final draft = InvoiceParser.parse(
        'فروشگاه\nقهوه ۱۲۰۰۰۰ ریال\nجمع جزء ۱۲۰۰۰۰ ریال\nمالیات ۱۲۰۰۰ ریال\nتخفیف ۵۰۰۰ ریال\nقابل پرداخت ۱۲۷۰۰۰ ریال',
      );
      expect(draft.currency, InvoiceCurrency.rial);
      expect(draft.subtotal, 12000);
      expect(draft.tax, 1200);
      expect(draft.discount, 500);
      expect(draft.suggestedTotal, 12700);
      expect(draft.lineItems.single.amount, 12000);
    });

    test('does not mistake invoice identifiers for payable total', () {
      final draft = InvoiceParser.parse('فروشگاه\nشماره فاکتور 99887766\nتلفن 09121234567\nکالا 45000');
      expect(draft.suggestedTotal, isNull);
      expect(draft.warnings, isNotEmpty);
    });

    test('does not infer total from the largest item amount', () {
      final draft = InvoiceParser.parse('Shop\nItem 35,000\nItem 125,000');
      expect(draft.suggestedTotal, isNull);
      expect(draft.lineItems.length, 2);
    });

    test('parses decimal and thousands separators distinctly', () {
      final draft = InvoiceParser.parse('Shop\nSubtotal 12.50\nGrand Total 1.250,50');
      expect(draft.subtotal, 13);
      expect(draft.suggestedTotal, 1251);
    });

    test('uses the labelled total value rather than a later payment amount', () {\n      final draft = InvoiceParser.parse('فروشگاه\\nقابل پرداخت ۱۲۵۰۰۰ پرداخت نقدی ۵۰۰۰۰ تومان');\n      expect(draft.suggestedTotal, 125000);\n    });\n\n    test('keeps empty scans without inventing a total', () {
      final draft = InvoiceParser.parse('');
      expect(draft.suggestedTotal, isNull);
      expect(draft.amountCandidates, isEmpty);
    });
  });
}
