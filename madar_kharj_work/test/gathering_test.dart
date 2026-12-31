import 'package:flutter_test/flutter_test.dart';
import 'package:madar_kharj/domain/gathering.dart';

void main() {
  group('Gathering', () {
    test('round trips members, expenses and archive state', () {
      final createdAt = DateTime.utc(2026, 12, 30, 12);
      final archivedAt = DateTime.utc(2026, 12, 31, 12);
      final gathering = Gathering(
        id: 'trip-1',
        title: 'سفر شمال',
        createdAt: createdAt,
        archivedAt: archivedAt,
        people: ['علی', 'سارا'],
        costs: [
          {'title': 'ناهار', 'amount': 450000, 'payer': 'علی'},
        ],
        memberContacts: {
          'علی': {'phone': '+989121234567', 'smsConsent': true},
        },
      );

      final restored = Gathering.fromJson(gathering.toJson());
      expect(restored.id, 'trip-1');
      expect(restored.title, 'سفر شمال');
      expect(restored.createdAt, createdAt);
      expect(restored.archivedAt, archivedAt);
      expect(restored.isArchived, isTrue);
      expect(restored.people, ['علی', 'سارا']);
      expect(restored.costs.single['amount'], 450000);
      expect(restored.memberContacts['علی']?['phone'], '+989121234567');
      expect(restored.memberContacts['علی']?['smsConsent'], isTrue);
      expect(restored.archive().restore().memberContacts['علی']?['phone'], '+989121234567');
    });

    test('migrates existing single-gathering data without losing records', () {
      final legacyPeople = ['علی', 'مینا'];
      final legacyCosts = [
        {'title': 'شام', 'amount': 780000, 'payer': 'مینا', 'participants': ['علی', 'مینا']},
      ];

      final migrated = Gathering.migrateLegacy(
        people: legacyPeople,
        costs: legacyCosts,
      );

      expect(migrated.id, 'default');
      expect(migrated.title, 'دورهمی من');
      expect(migrated.people, legacyPeople);
      expect(migrated.costs, legacyCosts);
      expect(migrated.isArchived, isFalse);
    });

    test('restoring an archived gathering clears archive state', () {
      final archived = Gathering(
        id: 'g-1',
        title: 'دورهمی',
        createdAt: DateTime.utc(2026),
        archivedAt: DateTime.utc(2026, 12),
        people: const [],
        costs: const [],
      );

      expect(archived.restore().isArchived, isFalse);
      expect(archived.restore().id, archived.id);
    });

    test('rejects empty identifiers and titles', () {
      expect(
        () => Gathering(
          id: ' ',
          title: 'عنوان',
          createdAt: DateTime.utc(2026),
          people: const [],
          costs: const [],
        ),
        throwsArgumentError,
      );
      expect(
        () => Gathering(
          id: 'g-1',
          title: ' ',
          createdAt: DateTime.utc(2026),
          people: const [],
          costs: const [],
        ),
        throwsArgumentError,
      );
    });
  });
}
