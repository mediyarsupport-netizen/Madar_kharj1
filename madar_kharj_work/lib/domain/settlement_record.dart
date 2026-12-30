/// A confirmed payment between two members that reduces an outstanding debt.
class SettlementRecord {
  SettlementRecord({
    required this.id,
    required this.fromPerson,
    required this.toPerson,
    required this.amount,
    required this.createdAt,
    this.note = '',
  }) {
    if (id.trim().isEmpty) throw ArgumentError('شناسه تسویه نمی‌تواند خالی باشد.');
    if (fromPerson.trim().isEmpty || toPerson.trim().isEmpty) {
      throw ArgumentError('فرستنده و گیرنده باید مشخص باشند.');
    }
    if (fromPerson == toPerson) throw ArgumentError('فرستنده و گیرنده نمی‌توانند یک نفر باشند.');
    if (amount <= 0) throw ArgumentError.value(amount, 'amount', 'مبلغ باید بیشتر از صفر باشد.');
  }

  final String id;
  final String fromPerson;
  final String toPerson;
  final int amount;
  final DateTime createdAt;
  final String note;

  Map<String, dynamic> toJson() => {
    'id': id,
    'fromPerson': fromPerson,
    'toPerson': toPerson,
    'amount': amount,
    'createdAt': createdAt.toIso8601String(),
    'note': note,
  };

  factory SettlementRecord.fromJson(Map<String, dynamic> json) => SettlementRecord(
    id: json['id'] as String,
    fromPerson: json['fromPerson'] as String,
    toPerson: json['toPerson'] as String,
    amount: json['amount'] as int,
    createdAt: DateTime.parse(json['createdAt'] as String),
    note: json['note'] as String? ?? '',
  );
}
