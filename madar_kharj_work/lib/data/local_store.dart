import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../domain/gathering.dart';

/// Local, offline-first storage for Madar Kharj.
class LocalStore {
  static const String _dataKey = 'madar_data';
  static const int schemaVersion = 2;

  // Serialize writes so two quick edits cannot overwrite each other out of order.
  Future<void> _writeQueue = Future<void>.value();

  Future<Map<String, dynamic>> load() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_dataKey);
    if (raw == null || raw.trim().isEmpty) {
      final empty = Gathering.migrateLegacy(people: const [], costs: const []);
      return <String, dynamic>{
        'people': <String>[],
        'costs': <dynamic>[],
        'gatherings': <Gathering>[empty],
        'activeGatheringId': empty.id,
      };
    }

    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      throw const FormatException('ساختار اطلاعات ذخیره‌شده معتبر نیست.');
    }

    final hasVersion = decoded.containsKey('schemaVersion');
    if (hasVersion && decoded['schemaVersion'] is! int) {
      throw const FormatException('نسخه اطلاعات ذخیره‌شده معتبر نیست.');
    }
    final version = hasVersion ? decoded['schemaVersion'] as int : 0;
    if (version < 0 || version > schemaVersion) {
      throw FormatException('نسخه اطلاعات ذخیره‌شده پشتیبانی نمی‌شود: $version');
    }
    final payload = hasVersion ? decoded['data'] : decoded;
    if (payload is! Map) {
      throw const FormatException('بخش اطلاعات ذخیره‌شده پیدا نشد.');
    }

    final people = payload['people'] is List
        ? List<String>.from(payload['people'])
        : <String>[];
    final costs = payload['costs'] is List
        ? List<Map<String, dynamic>>.from(
            (payload['costs'] as List).map(
              (item) => Map<String, dynamic>.from(item as Map),
            ),
          )
        : <Map<String, dynamic>>[];

    // v0 (legacy) and v1 had a single gathering. Wrap that data without
    // changing member names, expense records, or historical participant lists.
    if (version < 2 || payload['gatherings'] is! List) {
      final migrated = Gathering.migrateLegacy(people: people, costs: costs);
      return <String, dynamic>{
        'people': people,
        'costs': costs,
        'gatherings': <Gathering>[migrated],
        'activeGatheringId': migrated.id,
      };
    }

    final gatherings = (payload['gatherings'] as List)
        .map((item) => Gathering.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
    if (gatherings.isEmpty) {
      throw const FormatException('حداقل یک دورهمی باید در اطلاعات ذخیره‌شده وجود داشته باشد.');
    }
    final requestedActiveId = payload['activeGatheringId'] as String?;
    final activeId = gatherings.any((item) => item.id == requestedActiveId)
        ? requestedActiveId!
        : gatherings.first.id;

    return <String, dynamic>{
      'people': people,
      'costs': costs,
      'gatherings': gatherings,
      'activeGatheringId': activeId,
    };
  }

  Future<void> save({
    required List<String> people,
    required List<Map<String, dynamic>> costs,
    List<Gathering>? gatherings,
    String? activeGatheringId,
  }) {
    final safeGatherings = gatherings ??
        <Gathering>[
          Gathering.migrateLegacy(people: people, costs: costs),
        ];
    if (safeGatherings.isEmpty) {
      throw ArgumentError('حداقل یک دورهمی باید برای ذخیره وجود داشته باشد.');
    }
    final selectedId = safeGatherings.any((item) => item.id == activeGatheringId)
        ? activeGatheringId!
        : safeGatherings.first.id;

    // Capture an immutable JSON snapshot before queuing the disk write.
    final snapshot = jsonEncode({
      'schemaVersion': schemaVersion,
      'data': {
        // Keep these fields during the transition so older app code remains
        // readable while the multi-gathering UI is introduced.
        'people': List<String>.from(people),
        'costs': costs.map((cost) => Map<String, dynamic>.from(cost)).toList(),
        'gatherings': safeGatherings.map((item) => item.toJson()).toList(),
        'activeGatheringId': selectedId,
      },
    });

    final nextWrite = _writeQueue.then((_) async {
      final preferences = await SharedPreferences.getInstance();
      final success = await preferences.setString(_dataKey, snapshot);
      if (!success) {
        throw StateError('ذخیره اطلاعات روی گوشی انجام نشد.');
      }
    });
    _writeQueue = nextWrite.catchError((Object _) {});
    return nextWrite;
  }

  Future<void> flush() => _writeQueue;
}
