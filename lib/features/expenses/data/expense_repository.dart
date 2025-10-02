import 'package:supabase_flutter/supabase_flutter.dart';

class ExpenseRepository {
  final _db = Supabase.instance.client;

  Future<Map<String, dynamic>> addExpense({
    required String groupId,
    required String description,
    required double amount,
    required String currency,
    required String payerId,
    required DateTime expenseDate,
    required List<Map<String, dynamic>> splits, // [{user_id, share_amount}]
    double? fxRate,
  }) async {
    final uid = _db.auth.currentUser!.id;

    final exp = await _db.from('expenses').insert({
      'group_id': groupId,
      'description': description,
      'amount': amount,
      'currency': currency,
      'fx_rate': fxRate,
      'payer_id': payerId,
      'expense_date': expenseDate.toIso8601String(),
      'created_by': uid,
    }).select().single();

    // ✅ ป้องกัน error type cast
    final expenseData = Map<String, dynamic>.from(exp as Map);

    if (splits.isNotEmpty) {
      final rows = splits.map((s) => {
            'expense_id': expenseData['id'],
            'user_id': s['user_id'],
            'share_amount': s['share_amount'],
          });
      await _db.from('expense_splits').insert(rows.toList());
    }

    return expenseData;
  }

  Future<List<Map<String, dynamic>>> listExpenses(String groupId) async {
    final res = await _db
        .from('expenses')
        .select(
            'id, description, amount, currency, expense_date, payer_id, expense_splits(user_id, share_amount)')
        .eq('group_id', groupId)
        .order('expense_date', ascending: false)
        .order('created_at', ascending: false);

    // ✅ แปลง list ให้เป็น Map<String, dynamic>
    return (res as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }
}
