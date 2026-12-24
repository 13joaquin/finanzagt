import 'package:cloud_firestore/cloud_firestore.dart';

import '../model/fixed_expenses_model.dart';

class FixedExpensesRepository {
  final FirebaseFirestore _firestore;

  FixedExpensesRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  Stream<List<FixedExpenseModel>> watchFixedExpenses(String uid) {
    return _firestore
        .collection('users')
        .doc(uid)
        .collection('fixed_expenses')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => FixedExpenseModel.fromFirestore(doc))
              .toList(),
        );
  }

  Future<void> createFixedExpense({
    required String uid,
    required String title,
    required double amount,
  }) async {
    await _firestore
        .collection('users')
        .doc(uid)
        .collection('fixed_expenses')
        .add({
          'title': title,
          'amount': amount,
          'isPaid': false,
          'color': '#4A47F6',
        });
  }

  Future<void> updateFixedExpense({
    required String uid,
    required String docId,
    required String title,
    required double amount,
  }) async {
    await _firestore
        .collection('users')
        .doc(uid)
        .collection('fixed_expenses')
        .doc(docId)
        .update({'title': title, 'amount': amount});
  }

  Future<void> deleteFixedExpense({
    required String uid,
    required String docId,
  }) async {
    await _firestore
        .collection('users')
        .doc(uid)
        .collection('fixed_expenses')
        .doc(docId)
        .delete();
  }

  Future<void> payFixedExpense({
    required String uid,
    required String docId,
  }) async {
    final userRef = _firestore.collection('users').doc(uid);
    final fixedExpenseRef = userRef.collection('fixed_expenses').doc(docId);
    final newTransactionRef = userRef.collection('transactions').doc();

    await _firestore.runTransaction((transaction) async {
      final userSnapshot = await transaction.get(userRef);
      final fixedExpenseSnapshot = await transaction.get(fixedExpenseRef);

      if (!userSnapshot.exists) {
        throw Exception('El usuario no existe.');
      }

      if (!fixedExpenseSnapshot.exists) {
        throw Exception('El gasto fijo ya no existe.');
      }

      final fixedExpenseData = fixedExpenseSnapshot.data();

      if (fixedExpenseData?['isPaid'] == true) {
        throw Exception('El gasto fijo ya fue pagado.');
      }

      final title = fixedExpenseData?['title'] as String?;
      final amount = (fixedExpenseData?['amount'] as num?)?.toDouble();

      if (title == null || title.trim().isEmpty) {
        throw Exception('El gasto fijo no tiene un título válido.');
      }

      if (amount == null || amount < 0) {
        throw Exception('El gasto fijo no tiene un monto válido.');
      }

      final userData = userSnapshot.data();

      final currentSafe =
          (userData?['safe_balance'] as num?)?.toDouble() ?? 0.0;

      final currentNetWorth =
          (userData?['net_worth'] as num?)?.toDouble() ?? 0.0;

      transaction.update(userRef, {
        'safe_balance': currentSafe - amount,
        'net_worth': currentNetWorth - amount,
      });

      transaction.set(newTransactionRef, {
        'title': 'Pago Fijo: $title',
        'amount': amount,
        'type': 'expense',
        'category': 'Gastos Fijos',
        'date': Timestamp.now(),
      });

      transaction.update(fixedExpenseRef, {'isPaid': true});
    });
  }
}
