import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:fpdart/fpdart.dart';
import 'package:bloc_test/bloc_test.dart';

import 'package:spend_arc/core/error/failures.dart';
import 'package:spend_arc/core/usecase/usecase.dart';
import 'package:spend_arc/domain/entities/transaction_entity.dart';
import 'package:spend_arc/domain/repositories/transaction_repository.dart';
import 'package:spend_arc/domain/usecases/get_transactions_usecase.dart';
import 'package:spend_arc/domain/usecases/add_transaction_usecase.dart';
import 'package:spend_arc/domain/usecases/delete_transaction_usecase.dart';
import 'package:spend_arc/domain/usecases/watch_transactions_usecase.dart';
import 'package:spend_arc/presentation/blocs/transaction_bloc.dart';
import 'package:spend_arc/presentation/blocs/transaction_event.dart';
import 'package:spend_arc/presentation/blocs/transaction_state.dart';

// Setup Mock classes
class MockTransactionRepository extends Mock implements TransactionRepository {}
class MockGetTransactionsUseCase extends Mock implements GetTransactionsUseCase {}
class MockAddTransactionUseCase extends Mock implements AddTransactionUseCase {}
class MockDeleteTransactionUseCase extends Mock implements DeleteTransactionUseCase {}
class MockWatchTransactionsUseCase extends Mock implements WatchTransactionsUseCase {}

void main() {
  late MockTransactionRepository mockRepository;
  late MockGetTransactionsUseCase mockGetUseCase;
  late MockAddTransactionUseCase mockAddUseCase;
  late MockDeleteTransactionUseCase mockDeleteUseCase;
  late MockWatchTransactionsUseCase mockWatchUseCase;
  late TransactionBloc bloc;

  final testTransactions = [
    TransactionEntity(
      id: '1',
      amount: 100.0,
      category: 'Food',
      date: DateTime(2026, 5, 21),
      isExpense: true,
    ),
    TransactionEntity(
      id: '2',
      amount: 5000.0,
      category: 'Salary',
      date: DateTime(2026, 5, 21),
      isExpense: false,
    ),
  ];

  setUpAll(() {
    registerFallbackValue(TransactionEntity(
      id: '',
      amount: 0.0,
      category: '',
      date: DateTime.now(),
      isExpense: true,
    ));
  });

  setUp(() {
    mockRepository = MockTransactionRepository();
    mockGetUseCase = MockGetTransactionsUseCase();
    mockAddUseCase = MockAddTransactionUseCase();
    mockDeleteUseCase = MockDeleteTransactionUseCase();
    mockWatchUseCase = MockWatchTransactionsUseCase();

    // Stub watchTransactions stream to return an empty stream:
    when(() => mockWatchUseCase.call()).thenAnswer((_) => const Stream<void>.empty());

    bloc = TransactionBloc(
      getTransactionsUseCase: mockGetUseCase,
      deleteTransactionUseCase: mockDeleteUseCase,
      addTransactionUseCase: mockAddUseCase,
      watchTransactionsUseCase: mockWatchUseCase,
    );
  });

  tearDown(() {
    bloc.close();
  });

  group('Unit Tests (Module 5)', () {
    // Test 1: GetTransactionsUseCase Unit Test
    test('GetTransactionsUseCase should return a list of transactions from repository', () async {
      when(() => mockRepository.getTransactions())
          .thenAnswer((_) async => Either.right(testTransactions));

      final getUseCase = GetTransactionsUseCase(mockRepository);
      final result = await getUseCase(NoParams());

      expect(result, Either.right(testTransactions));
      verify(() => mockRepository.getTransactions()).called(1);
    });

    // Test 2: AddTransactionUseCase Unit Test
    test('AddTransactionUseCase should execute successfully when repository persists entity', () async {
      final newEntity = testTransactions.first;
      when(() => mockRepository.addTransaction(any()))
          .thenAnswer((_) async => Either.right(null));

      final addUseCase = AddTransactionUseCase(mockRepository);
      final result = await addUseCase(newEntity);

      expect(result, Either.right(null));
      verify(() => mockRepository.addTransaction(newEntity)).called(1);
    });

    // Test 3: TransactionBloc LoadTransactions State Transition Test
    blocTest<TransactionBloc, TransactionState>(
      'TransactionBloc should emit Loading then Loaded state with list when LoadTransactions succeeds',
      build: () {
        when(() => mockGetUseCase(any()))
            .thenAnswer((_) async => Either.right(testTransactions));
        return bloc;
      },
      act: (b) => b.add(LoadTransactions()),
      expect: () => [
        isA<TransactionLoading>(),
        isA<TransactionLoaded>().having((s) => s.transactions, 'transactions', testTransactions),
      ],
    );

    // Test 4: TransactionBloc Optimistic Addition State Test
    blocTest<TransactionBloc, TransactionState>(
      'TransactionBloc should emit Loaded state with isPending transaction immediately (optimistic update)',
      build: () {
        when(() => mockAddUseCase(any()))
            .thenAnswer((_) async => Either.right(null));
        when(() => mockGetUseCase(any()))
            .thenAnswer((_) async => Either.right(testTransactions));
        return bloc;
      },
      seed: () => TransactionLoaded(testTransactions),
      act: (b) => b.add(AddTransactionLocal(
        amount: 200.0,
        category: 'Utilities',
        isExpense: true,
      )),
      expect: () => [
        isA<TransactionLoaded>().having((s) => s.transactions.last.isPending, 'isPending', true),
        isA<TransactionLoaded>().having((s) => s.transactions.last.isPending, 'isPending', false),
      ],
    );

    // Test 5: TransactionBloc Optimistic Rollback State Test
    blocTest<TransactionBloc, TransactionState>(
      'TransactionBloc should rollback addition and emit rollbackMessage when repository write fails',
      build: () {
        when(() => mockAddUseCase(any()))
            .thenAnswer((_) async => Either.left(ServerFailure('Connection Lost')));
        return bloc;
      },
      seed: () => TransactionLoaded(testTransactions),
      act: (b) => b.add(AddTransactionLocal(
        amount: 200.0,
        category: 'Utilities',
        isExpense: true,
      )),
      verify: (b) {
        final state = b.state as TransactionLoaded;
        expect(state.transactions, testTransactions); // Reverted to the original list
        expect(state.rollbackMessage, contains('Failed to persist')); // Rollback warning
      },
    );
  });
}
