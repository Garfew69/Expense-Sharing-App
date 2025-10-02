import 'package:supabase_flutter/supabase_flutter.dart';

class SettlementRepository {
  final _db = Supabase.instance.client;

  /// บันทึกการชำระหนี้ และคืน settlement ที่สร้าง
  Future<Map<String, dynamic>> recordSettlement({
    required String groupId,
    required String fromUserId,
    required String toUserId,
    required double amount,
    String currency = 'THB',
    String? note,
  }) async {
    final inserted = await _db.from('settlements').insert({
      'group_id': groupId,
      'from_user_id': fromUserId,
      'to_user_id': toUserId,
      'amount': amount,
      'currency': currency,
      'note': note,
    }).select().single();

    // ✅ แปลงให้เป็น Map<String, dynamic> ปลอดภัย
    return Map<String, dynamic>.from(inserted as Map);
  }

  /// ดึงรายการ settlement ของกลุ่ม
  Future<List<Map<String, dynamic>>> listSettlements(String groupId) async {
    final res = await _db
        .from('settlements')
        .select(
            'id, group_id, from_user_id, to_user_id, amount, currency, note, created_at')
        .eq('group_id', groupId)
        .order('created_at', ascending: false);

    // ✅ แปลง list ให้ถูกต้อง
    return (res as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }
}
