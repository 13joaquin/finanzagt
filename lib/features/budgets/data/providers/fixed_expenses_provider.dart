import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../model/fixed_expenses_model.dart';
import '../repositories/fixed_expenses_repository.dart';

final fixedExpensesRepositoryProvider = Provider<FixedExpensesRepository>((
  ref,
) {
  return FixedExpensesRepository();
});

final fixedExpensesProvider =
    StreamProvider.family<List<FixedExpenseModel>, String>((
      ref,
      uid,
    ) {
      return ref.watch(fixedExpensesRepositoryProvider).watchFixedExpenses(uid);
    });

