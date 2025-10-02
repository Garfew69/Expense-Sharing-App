import 'package:supabase_flutter/supabase_flutter.dart';

class PaymentMethodRepository {
  final _db = Supabase.instance.client;

  Future<List<Map<String, dynamic>>> listByGroup(String groupId) async {
    final res = await _db
        .from('payment_methods')
        .select()
        .eq('group_id', groupId)
        .order('created_at', ascending: false);

    return (res as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  Future<Map<String, dynamic>> add({
    required String groupId,
    required String type, 
    required String displayName,
    String? accountName,
    String? accountNumber,
    String? note,
    String? qrUrl,
  }) async {
    final uid = _db.auth.currentUser!.id;

    final inserted = await _db
        .from('payment_methods')
        .insert({
          'group_id': groupId,
          'type': type,
          'display_name': displayName,
          'account_name': accountName,
          'account_number': accountNumber,
          'note': note,
          'qr_url': qrUrl,
          'created_by': uid,
        })
        .select()
        .single();

    
    return Map<String, dynamic>.from(inserted as Map);
  }

  Future<void> remove(String id) async {
    await _db.from('payment_methods').delete().eq('id', id);
  }
}
