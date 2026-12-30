import 'package:flutter_test/flutter_test.dart';
import 'package:madar_kharj/domain/settlement_engine.dart';

void main() {
  group('SettlementEngine', () {
    test('validates exact custom allocation', () {
      expect(() => SettlementEngine.validateShares(total: 1000, shares: {'A': 400, 'B': 600}), returnsNormally);
      expect(() => SettlementEngine.validateShares(total: 1000, shares: {'A': 400, 'B': 500}), throwsArgumentError);
      expect(() => SettlementEngine.validateShares(total: 100, shares: {'A': -1, 'B': 101}), throwsArgumentError);
    });

    test('calculates balances from multiple payments and shares', () {
      expect(SettlementEngine.balances(
        paidByPerson: {'A': 900, 'B': 300},
        shareByPerson: {'A': 400, 'B': 400, 'C': 400},
      ), {'A': 500, 'B': -100, 'C': -400});
    });

    test('creates a compact settlement plan', () {
      final transfers = SettlementEngine.suggestTransfers({'A': 500, 'B': -100, 'C': -400});
      expect(transfers, hasLength(2));
      expect(transfers.map((t) => t.amount).reduce((a, b) => a + b), 500);
      expect(transfers.every((t) => t.amount > 0), isTrue);
      expect(transfers.map((t) => t.from).toSet(), {'B', 'C'});
      expect(transfers.every((t) => t.to == 'A'), isTrue);
    });

    test('rejects unbalanced ledgers', () {
      expect(() => SettlementEngine.balances(paidByPerson: {'A': 100}, shareByPerson: {'B': 50}), throwsArgumentError);
      expect(() => SettlementEngine.suggestTransfers({'A': 100, 'B': -50}), throwsArgumentError);
    });

    test('handles a fully settled group', () {
      expect(SettlementEngine.suggestTransfers({'A': 0, 'B': 0}), isEmpty);
    });
  });
}
