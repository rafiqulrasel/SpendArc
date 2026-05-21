class TransactionEntity {
  final String id;
  final double amount;
  final String category;
  final DateTime date;
  final bool isExpense;
  bool isPending;

  TransactionEntity({
    required this.id,
    required this.amount,
    required this.category,
    required this.date,
    required this.isExpense,
    this.isPending = false,
  });

  TransactionEntity copyWith({
    String? id,
    double? amount,
    String? category,
    DateTime? date,
    bool? isExpense,
    bool? isPending,
  }) {
    return TransactionEntity(
      id: id ?? this.id,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      date: date ?? this.date,
      isExpense: isExpense ?? this.isExpense,
      isPending: isPending ?? this.isPending,
    );
  }
}