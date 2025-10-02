import 'package:supabase_flutter/supabase_flutter.dart';

class GroupRepository {
  final _db = Supabase.instance.client;

  Future<List<Map<String, dynamic>>> myGroups() async {
    final uid = _db.auth.currentUser!.id;
    final res = await _db
        .from('groups')
        .select('id, name, default_currency, group_members!inner(user_id)')
        .eq('group_members.user_id', uid)
        .order('created_at', ascending: false);

    // ✅ แปลง list ให้เป็น Map<String, dynamic>
    return (res as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  Future<Map<String, dynamic>> createGroup(String name, {String currency = 'THB'}) async {
    try {
      final uid = _db.auth.currentUser!.id;

      // 1) สร้างกลุ่ม
      final inserted = await _db
          .from('groups')
          .insert({
            'name': name,
            'owner_id': uid,
            'default_currency': currency,
          })
          .select('id, name, default_currency, owner_id')
          .single();

      // ✅ ป้องกัน cast error
      final groupData = Map<String, dynamic>.from(inserted as Map);

      // 2) ใส่ตัวเองเป็นสมาชิกกลุ่ม
      await _db.from('group_members').insert({
        'group_id': groupData['id'],
        'user_id': uid,
        'role': 'owner',
      });

      return groupData;
    } on PostgrestException catch (e) {
      throw Exception(e.message ?? 'สร้างกลุ่มไม่สำเร็จ (สิทธิ์/RLS?)');
    } catch (e) {
      throw Exception('สร้างกลุ่มไม่สำเร็จ: $e');
    }
  }

  Future<Map<String, dynamic>> groupInfo(String groupId) async {
    final res = await _db
        .from('groups')
        .select('id, name, default_currency')
        .eq('id', groupId)
        .single();

    // ✅ ป้องกัน error type cast
    return Map<String, dynamic>.from(res as Map);
  }

  Future<List<Map<String, dynamic>>> members(String groupId) async {
    final res = await _db
        .from('group_members')
        .select('user_id, role, profiles(display_name, email)')
        .eq('group_id', groupId);

    // ✅ แปลง list
    return (res as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }
}
