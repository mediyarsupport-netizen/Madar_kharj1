import 'package:flutter_test/flutter_test.dart';
import 'package:madar_kharj/data/local_store.dart';
import 'package:madar_kharj/domain/gathering.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('LocalStore', () {
    test('loads an empty store with a default gathering', () async {
      final data = await LocalStore().load();
      expect(data['people'], isEmpty);
      expect(data['costs'], isEmpty);
      expect((data['gatherings'] as List<Gathering>).single.id, 'default');
      expect(data['activeGatheringId'], 'default');
    });

    test('migrates the legacy unversioned format without losing records', () async {
      SharedPreferences.setMockInitialValues({
        'madar_data': '{"people":["علی"],"costs":[{"title":"ناهار","amount":120000,"payer":"علی"}]}',
      });

      final data = await LocalStore().load();
      expect(data['people'], ['علی']);
      expect((data['costs'] as List).single['amount'], 120000);
      final gathering = (data['gatherings'] as List<Gathering>).single;
      expect(gathering.people, ['علی']);
      expect(gathering.costs.single['amount'], 120000);
    });

    test('migrates a version 1 envelope to one default gathering', () async {
      SharedPreferences.setMockInitialValues({
        'madar_data': '{"schemaVersion":1,"data":{"people":["سارا"],"costs":[{"title":"چای","amount":50000,"payer":"سارا"}]}}',
      });

      final data = await LocalStore().load();
      expect((data['gatherings'] as List<Gathering>).single.title, 'دورهمی من');
      expect(data['activeGatheringId'], 'default');
    });

    test('writes and reads multiple gatherings and active selection', () async {
      final store = LocalStore();
      final gatherings = [
        Gathering(
          id: 'g-1',
          title: 'سفر شمال',
          createdAt: DateTime.utc(2026, 12, 1),
          people: ['سارا'],
          costs: [{'title': 'بنزین', 'amount': 300000, 'payer': 'سارا'}],
        ),
        Gathering(
          id: 'g-2',
          title: 'دورهمی جمعه',
          createdAt: DateTime.utc(2026, 12, 2),
          people: ['علی', 'مینا'],
          costs: [],
        ),
      ];
      await store.save(
        people: gatherings.last.people,
        costs: gatherings.last.costs,
        gatherings: gatherings,
        activeGatheringId: 'g-1',
      );

      final data = await store.load();
      final restored = data['gatherings'] as List<Gathering>;
      expect(restored.map((item) => item.id), ['g-1', 'g-2']);
      expect(restored.first.costs.single['amount'], 300000);
      expect(data['activeGatheringId'], 'g-1');
    });

    test('writes and reads the version 2 envelope for legacy callers', () async {
      final store = LocalStore();
      await store.save(
        people: ['سارا', 'مینا'],
        costs: [{'title': 'قهوه', 'amount': 85000, 'payer': 'سارا'}],
      );

      final data = await store.load();
      expect(data['people'], ['سارا', 'مینا']);
      expect((data['costs'] as List).single['title'], 'قهوه');
      expect((data['gatherings'] as List<Gathering>).single.people, ['سارا', 'مینا']);
    });

    test('rejects an unsupported schema version', () async {
      SharedPreferences.setMockInitialValues({
        'madar_data': '{"schemaVersion":99,"data":{"people":[],"costs":[]}}',
      });

      expect(LocalStore().load(), throwsFormatException);
    });

    test('rejects a malformed versioned envelope', () async {
      SharedPreferences.setMockInitialValues({
        'madar_data': '{"schemaVersion":1,"data":null}',
      });

      expect(LocalStore().load(), throwsFormatException);
    });

    test('preserves order of consecutive saves', () async {
      final store = LocalStore();
      final first = store.save(people: ['اول'], costs: []);
      final second = store.save(people: ['دوم'], costs: []);
      await Future.wait([first, second]);

      expect((await store.load())['people'], ['دوم']);
    });
  });
}
