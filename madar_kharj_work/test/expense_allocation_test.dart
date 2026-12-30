import 'package:flutter_test/flutter_test.dart';
import 'package:madar_kharj/domain/expense_allocation.dart';

void main() {
  group('ExpenseAllocation', () {
    test('supports several payers and custom shares', () {
      final allocation = ExpenseAllocation(
        total: 1200,
        paidBy: {'A': 700, 'B': 500},
        shares: {'A': 200, 'B': 400, 'C': 600},
      );
      expect(allocation.paidBy.values.reduce((a, b) => a + b), 1200);
      expect(allocation.shares['C'], 600);
    });

    test('rejects payments that do not equal total', () {
      expect(() => ExpenseAllocation(
        total: 1000,
        paidBy: {'A': 400, 'B': 500},
        shares: {'A': 500, 'B': 500},
      ), throwsArgumentError);
    });

    test('rejects shares that do not equal total', () {
      expect(() => ExpenseAllocation(
        total: 1000,
        paidBy: {'A': 1000},
        shares: {'A': 400, 'B': 500},
      ), throwsArgumentError);
    });

    test('equal split distributes remainder without losing money', () {
      final allocation = ExpenseAllocation.equalSplit(
        total: 1001,
        paidBy: {'A': 600, 'B': 401},
        participants: ['A', 'B', 'C'],
      );
      expect(allocation.shares, {'A': 334, 'B': 334, 'C': 333});
      expect(allocation.shares.values.reduce((a, b) => a + b), 1001);
    });

    test('round trips through JSON', () {
      final original = ExpenseAllocation(
        total: 500,
        paidBy: {'A': 300, 'B': 200},
        shares: {'A': 250, 'B': 250},
      );
      expect(ExpenseAllocation.fromJson(original.toJson()).toJson(), original.toJson());
    });
  });
}
