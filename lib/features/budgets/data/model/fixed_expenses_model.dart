import 'package:cloud_firestore/cloud_firestore.dart';

class FixedExpenseModel {
  final String id;
  final String title;
  final double amount;
  final bool isPaid;
  final String color;

  const FixedExpenseModel({
    required this.id,
    required this.title,
    required this.amount,
    required this.isPaid,
    required this.color,
  });

  factory FixedExpenseModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? {};

    return FixedExpenseModel(
      id: doc.id,
      title: data['title'] as String? ?? 'Gasto Fijo',
      amount: (data['amount'] as num?)?.toDouble() ?? 0.0,
      isPaid: data['isPaid'] as bool? ?? false,
      color: data['color'] as String? ?? '#4A47F6',
    );
  }
}
