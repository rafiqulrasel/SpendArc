import 'package:objectbox/objectbox.dart';
import '../../domain/entities/transaction_entity.dart';

@Entity()
class TransactionModel extends TransactionEntity {
  @Id()
  int obId = 0;
  
  @Unique()
  final String remoteId;
  final double amountValue;
  final String categoryName;

  @Property(type: PropertyType.date)
  final DateTime transactionDate;

  final bool isExpenseType;
  
  @override
  // ignore: overridden_fields
  bool isPending;

  TransactionModel({
    required this.remoteId,
    required this.amountValue,
    required this.categoryName,
    required this.transactionDate,
    required this.isExpenseType,
    this.isPending = false,
  }) : super(
    id: remoteId,
    amount: amountValue,
    category: categoryName,
    date: transactionDate,
    isExpense: isExpenseType,
    isPending: isPending,
  );

  factory TransactionModel.fromEntity(TransactionEntity entity) {
    return TransactionModel(
      remoteId: entity.id,
      amountValue: entity.amount,
      categoryName: entity.category,
      transactionDate: entity.date,
      isExpenseType: entity.isExpense,
      isPending: entity.isPending,
    );
  }
}