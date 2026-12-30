/// Validated payment and share allocation for one expense.
class ExpenseAllocation {
  ExpenseAllocation({
    required this.total,
    required Map<String, int> paidBy,
    required Map<String, int> shares,
  })  : paidBy = Map<String, int>.unmodifiable(paidBy),
        shares = Map<String, int>.unmodifiable(shares) {
    if (total <= 0) {
      throw ArgumentError.value(total, 'total', 'Expense total must be positive.');
    }
    if (this.paidBy.isEmpty || this.paidBy.values.any((value) => value < 0)) {
      throw ArgumentError('At least one non-negative payment is required.');
    }
    if (this.shares.isEmpty || this.shares.values.any((value) => value < 0)) {
      throw ArgumentError('At least one non-negative share is required.');
    }
    final paidTotal = this.paidBy.values.fold<int>(0, (sum, value) => sum + value);
    final shareTotal = this.shares.values.fold<int>(0, (sum, value) => sum + value);
    if (paidTotal != total) {
      throw ArgumentError('Payments ($paidTotal) must equal expense total ($total).');
    }
    if (shareTotal != total) {
      throw ArgumentError('Shares ($shareTotal) must equal expense total ($total).');
    }
  }

  final int total;
  final Map<String, int> paidBy;
  final Map<String, int> shares;

  factory ExpenseAllocation.equalSplit({
    required int total,
    required Map<String, int> paidBy,
    required List<String> participants,
  }) {
    if (participants.isEmpty) {
      throw ArgumentError('At least one participant is required.');
    }
    final unique = participants.toSet().toList();
    final base = total ~/ unique.length;
    var remainder = total % unique.length;
    final shares = <String, int>{};
    for (final person in unique) {
      shares[person] = base + (remainder > 0 ? 1 : 0);
      if (remainder > 0) remainder--;
    }
    return ExpenseAllocation(total: total, paidBy: paidBy, shares: shares);
  }

  Map<String, dynamic> toJson() => {
        'total': total,
        'paidBy': Map<String, int>.from(paidBy),
        'shares': Map<String, int>.from(shares),
      };

  factory ExpenseAllocation.fromJson(Map<String, dynamic> json) =>
      ExpenseAllocation(
        total: json['total'] as int,
        paidBy: Map<String, int>.from(json['paidBy'] as Map),
        shares: Map<String, int>.from(json['shares'] as Map),
      );
}
