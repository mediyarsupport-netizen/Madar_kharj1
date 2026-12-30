import 'package:flutter_test/flutter_test.dart';
import 'package:madar_kharj/domain/settlement_record.dart';

void main() {
  group('SettlementRecord', () {
    SettlementRecord sample() => SettlementRecord(
      id: 's1', fromPerson: 'علی', toPerson: 'سارا',
      amount: 250000, createdAt: DateTime.utc(2026, 12, 30), note: 'کارت به کارت',
    );

    test('stores and restores a settlement record', () {
      final original = sample();
      final restored = SettlementRecord.fromJson(original.toJson());
      expect(restored.id, original.id);
      expect(restored.fromPerson, original.fromPerson);
      expect(restored.toPerson, original.toPerson);
      expect(restored.amount, original.amount);
      expect(restored.createdAt, original.createdAt);
      expect(restored.note, original.note);
    });

    test('rejects zero or negative amounts', () {
      expect(() => SettlementRecord(
        id: 's2', fromPerson: 'علی', toPerson: 'سارا',
        amount: 0, createdAt: DateTime.now(),
      ), throwsArgumentError);
    });

    test('rejects paying yourself', () {
      expect(() => SettlementRecord(
        id: 's3', fromPerson: 'علی', toPerson: 'علی',
        amount: 100, createdAt: DateTime.now(),
      ), throwsArgumentError);
    });

    test('rejects empty identities', () {
      expect(() => SettlementRecord(
        id: 's4', fromPerson: '', toPerson: 'سارا',
        amount: 100, createdAt: DateTime.now(),
      ), throwsArgumentError);
    });
  });
}
