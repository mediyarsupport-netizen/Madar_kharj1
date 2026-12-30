/// Pure Dart money-splitting and settlement logic for Madar Kharj.
/// All amounts are integer rials/tomans (never floating point).
class SettlementTransfer {
  const SettlementTransfer({required this.from, required this.to, required this.amount});
  final String from;
  final String to;
  final int amount;

  @override
  String toString() => '$from -> $to: $amount';
}

class SettlementEngine {
  /// Validates a custom allocation. Every share must be non-negative and the
  /// sum must match the expense exactly.
  static void validateShares({required int total, required Map<String, int> shares}) {
    if (total < 0) throw ArgumentError.value(total, 'total', 'must not be negative');
    if (shares.values.any((value) => value < 0)) {
      throw ArgumentError('Shares must not be negative.');
    }
    final allocated = shares.values.fold<int>(0, (sum, value) => sum + value);
    if (allocated != total) {
      throw ArgumentError('Allocated amount ($allocated) must equal expense total ($total).');
    }
  }

  /// Returns each person's net position: positive means they should receive
  /// money; negative means they owe money.
  static Map<String, int> balances({
    required Map<String, int> paidByPerson,
    required Map<String, int> shareByPerson,
  }) {
    final people = <String>{...paidByPerson.keys, ...shareByPerson.keys};
    final result = <String, int>{};
    for (final person in people) {
      final paid = paidByPerson[person] ?? 0;
      final share = shareByPerson[person] ?? 0;
      if (paid < 0 || share < 0) throw ArgumentError('Amounts must not be negative.');
      result[person] = paid - share;
    }
    final net = result.values.fold<int>(0, (sum, value) => sum + value);
    if (net != 0) {
      throw ArgumentError('Payments and allocated shares must have the same total.');
    }
    return result;
  }

  /// Greedy settlement minimization. Produces at most n-1 transfers for a
  /// balanced ledger and never creates a transfer with a zero amount.
  static List<SettlementTransfer> suggestTransfers(Map<String, int> netBalances) {
    final net = netBalances.values.fold<int>(0, (sum, value) => sum + value);
    if (net != 0) throw ArgumentError('Net balances must sum to zero.');

    final debtors = netBalances.entries
        .where((entry) => entry.value < 0)
        .map((entry) => MapEntry(entry.key, -entry.value))
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final creditors = netBalances.entries
        .where((entry) => entry.value > 0)
        .map((entry) => MapEntry(entry.key, entry.value))
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final transfers = <SettlementTransfer>[];
    var debtorIndex = 0;
    var creditorIndex = 0;
    while (debtorIndex < debtors.length && creditorIndex < creditors.length) {
      final debtor = debtors[debtorIndex];
      final creditor = creditors[creditorIndex];
      final amount = debtor.value < creditor.value ? debtor.value : creditor.value;
      if (amount > 0) {
        transfers.add(SettlementTransfer(from: debtor.key, to: creditor.key, amount: amount));
      }
      debtors[debtorIndex] = MapEntry(debtor.key, debtor.value - amount);
      creditors[creditorIndex] = MapEntry(creditor.key, creditor.value - amount);
      if (debtors[debtorIndex].value == 0) debtorIndex++;
      if (creditors[creditorIndex].value == 0) creditorIndex++;
    }
    return transfers;
  }
}
