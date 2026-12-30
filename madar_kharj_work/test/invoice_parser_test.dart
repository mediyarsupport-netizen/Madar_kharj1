import 'package:flutter_test/flutter_test.dart';
import 'package:madar_kharj/domain/invoice_parser.dart';

void main() {
  group('InvoiceParser', () {
    test('normalizes Persian and Arabic digits', () {
      expect(InvoiceParser.normalizeDigits('۱۲۳٤۵'), '12345');
    });

    test('prefers an explicitly labelled total', () {
      final draft = InvoiceParser.parse('Cafe\nCoffee 2 120,000\nCake 1 80,000\nGrand Total 200,000');
      expect(draft.suggestedTitle, 'Cafe');
      expect(draft.suggestedTotal, 200000);
      expect(draft.lineItems.first.description, 'Coffee');
      expect(draft.lineItems.first.quantity, 2);
      expect(draft.lineItems.first.amount, 120000);
      expect(draft.lineItems.length, 2);
    });

    test('uses the largest amount as a fallback suggestion', () {
      final draft = InvoiceParser.parse('Shop\nItem 35,000\nItem 125,000');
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
