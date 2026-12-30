import 'package:flutter_test/flutter_test.dart';
import 'package:madar_kharj/data/local_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('LocalStore', () {
    test('loads an empty store when no data exists', () async {
      final data = await LocalStore().load();
      expect(data['people'], isEmpty);
      expect(data['costs'], isEmpty);
    });

    test('continues to read the legacy unversioned format', () async {
      SharedPreferences.setMockInitialValues({
        'madar_data': '{"people":["علی"],"costs":[{"title":"ناهار","amount":120000,"payer":"علی"}]}',
      });

      final data = await LocalStore().load();
      expect(data['people'], ['علی']);
      expect((data['costs'] as List).single['amount'], 120000);
    });

    test('writes and reads the versioned envelope', () async {
      final store = LocalStore();
      await store.save(
        people: ['سارا', 'مینا'],
        costs: [
          {'title': 'قهوه', 'amount': 85000, 'payer': 'سارا'},
        ],
      );

      final data = await store.load();
      expect(data['people'], ['سارا', 'مینا']);
      expect((data['costs'] as List).single['title'], 'قهوه');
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
