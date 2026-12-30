import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Local, offline-first storage for Madar Kharj.
///
/// Version 1 keeps the existing SharedPreferences key and data shape readable,
/// so installing this update does not discard data created by earlier builds.
class LocalStore {
  static const String _dataKey = 'madar_data';
  static const int schemaVersion = 1;

  // Serialize writes so two quick edits cannot overwrite each other out of order.
  Future<void> _writeQueue = Future<void>.value();

  Future<Map<String, dynamic>> load() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_dataKey);
    if (raw == null || raw.trim().isEmpty) {
      return <String, dynamic>{'people': <String>[], 'costs': <dynamic>[]};
    }

    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      throw const FormatException('ساختار اطلاعات ذخیره‌شده معتبر نیست.');
    }

    // Accept the legacy payload and the current versioned envelope.
    // Refuse unknown versions instead of silently interpreting them as v1.
    final hasVersion = decoded.containsKey('schemaVersion');
    if (hasVersion && decoded['schemaVersion'] is! int) {
      throw const FormatException('نسخه اطلاعات ذخیره‌شده معتبر نیست.');
    }
    if (hasVersion && decoded['schemaVersion'] != schemaVersion) {
      throw FormatException(
        'نسخه اطلاعات ذخیره‌شده پشتیبانی نمی‌شود: ${decoded['schemaVersion']}',
      );
    }
    final payload = hasVersion ? decoded['data'] : decoded;
    if (payload is! Map) {
      throw const FormatException('بخش اطلاعات ذخیره‌شده پیدا نشد.');
    }

    return <String, dynamic>{
      'people': payload['people'] is List
          ? List<String>.from(payload['people'])
          : <String>[],
      'costs': payload['costs'] is List
          ? List<dynamic>.from(payload['costs'])
          : <dynamic>[],
    };
  }

  Future<void> save({
    required List<String> people,
    required List<Map<String, dynamic>> costs,
  }) {
    // Capture an immutable JSON snapshot before queuing the disk write.
    final snapshot = jsonEncode({
      'schemaVersion': schemaVersion,
      'data': {
        'people': List<String>.from(people),
        'costs': costs.map((cost) => Map<String, dynamic>.from(cost)).toList(),
      },
    });

    final nextWrite = _writeQueue.then((_) async {
      final preferences = await SharedPreferences.getInstance();
      final success = await preferences.setString(_dataKey, snapshot);
      if (!success) {
        throw StateError('ذخیره اطلاعات روی گوشی انجام نشد.');
      }
    });
    // Keep the caller's Future error visible, but recover the internal queue
    // so one failed write cannot permanently block every later save.
    _writeQueue = nextWrite.catchError((Object _) {});
    return nextWrite;
  }

  Future<void> flush() => _writeQueue;
}
