import 'package:flutter_test/flutter_test.dart';
import 'package:madar_kharj/domain/invoice_parser.dart';

void main() {
  group('InvoiceParser', () {
    test('normalizes Persian and Arabic digits', () {
      expect(InvoiceParser.normalizeDigits('۱۲۳٤۵'), '12345');
    });

    test('prefers an explicitly labelled total', () {
      final draft = InvoiceParser.parse('Cafe\\nCoffee 2 120,000\\nCake 1 80,000\\nGrand Total 200,000');
      expect(draft.suggestedTitle, 'Cafe');
      expect(draft.suggestedTotal, 200000);
      expect(draft.lineItems.first.description, 'Coffee');
      expect(draft.lineItems.first.quantity, 2);
      expect(draft.lineItems.first.amount, 120000);
      expect(draft.lineItems.length, 2);
    });

    test('extracts tax, discount and subtotal without treating them as items', () {
      final draft = InvoiceParser.parse(
        'Cafe\\nCoffee 120,000\\nSubtotal 120,000\\nVAT 12,000\\nDiscount 5,000\\nGrand Total 127,000',
      );
      expect(draft.subtotal, 120000);
      expect(draft.tax, 12000);
      expect(draft.discount, 5000);
      expect(draft.suggestedTotal, 127000);
      expect(draft.lineItems.length, 1);
      expect(draft.lineItems.single.description, 'Coffee');
    });

    test('recognizes Persian summary labels', () {
      final draft = InvoiceParser.parse(
        'کافه\\nقهوه ۱۲۰۰۰۰\\nجمع جزء ۱۲۰۰۰۰\\nمالیات ۱۲۰۰۰\\nتخفیف ۵۰۰۰\\nقابل پرداخت ۱۲۷۰۰۰',
      );
      expect(draft.subtotal, 120000);
      expect(draft.tax, 12000);
      expect(draft.discount, 5000);
      expect(draft.suggestedTotal, 127000);
      expect(draft.lineItems.length, 1);
    });

    test('uses the largest amount as a fallback suggestion', () {
      final draft = InvoiceParser.parse('Shop\\nItem 35,000\\nItem 125,000');
      expect(draft.suggestedTotal, 125000);
      expect(draft.lineItems.length, 2);
    });

    test('keeps empty scans without inventing a total', () {
      final draft = InvoiceParser.parse('');
      expect(draft.suggestedTotal, isNull);
      expect(draft.amountCandidates, isEmpty);
    });
  });
}
