/// A single expense gathering. Each gathering owns a snapshot of its members
/// and expenses so that separate trips or events never share financial state.
class Gathering {
  Gathering({
    required this.id,
    required this.title,
    required this.createdAt,
    required List<String> people,
    required List<Map<String, dynamic>> costs,
    this.archivedAt,
  })  : people = List<String>.unmodifiable(people),
        costs = List<Map<String, dynamic>>.unmodifiable(
          costs.map((cost) => Map<String, dynamic>.unmodifiable(cost)),
        ) {
    if (id.trim().isEmpty) {
      throw ArgumentError.value(id, 'id', 'شناسه دورهمی نمی‌تواند خالی باشد.');
    }
    if (title.trim().isEmpty) {
      throw ArgumentError.value(title, 'title', 'عنوان دورهمی نمی‌تواند خالی باشد.');
    }
  }

  final String id;
  final String title;
  final DateTime createdAt;
  final DateTime? archivedAt;
  final List<String> people;
  final List<Map<String, dynamic>> costs;

  bool get isArchived => archivedAt != null;

  Gathering archive([DateTime? at]) => Gathering(
        id: id,
        title: title,
        createdAt: createdAt,
        archivedAt: at ?? DateTime.now(),
        people: people,
        costs: costs,
      );

  Gathering restore() => Gathering(
        id: id,
        title: title,
        createdAt: createdAt,
        people: people,
        costs: costs,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'createdAt': createdAt.toIso8601String(),
        'archivedAt': archivedAt?.toIso8601String(),
        'people': people,
        'costs': costs.map((cost) => Map<String, dynamic>.from(cost)).toList(),
      };

  factory Gathering.fromJson(Map<String, dynamic> json) {
    final rawPeople = json['people'];
    final rawCosts = json['costs'];
    return Gathering(
      id: json['id'] as String,
      title: json['title'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      archivedAt: json['archivedAt'] == null
          ? null
          : DateTime.parse(json['archivedAt'] as String),
      people: rawPeople is List ? List<String>.from(rawPeople) : const [],
      costs: rawCosts is List
          ? rawCosts.map((item) => Map<String, dynamic>.from(item as Map)).toList()
          : const [],
    );
  }

  /// Converts the app's original single-gathering data into one default
  /// gathering. Existing member names and expense records are preserved.
  static Gathering migrateLegacy({
    required List<String> people,
    required List<Map<String, dynamic>> costs,
  }) =>
      Gathering(
        id: 'default',
        title: 'دورهمی من',
        createdAt: DateTime.fromMillisecondsSinceEpoch(0),
        people: people,
        costs: costs,
      );
}
