import 'package:supabase_flutter/supabase_flutter.dart';

class AuthRepository {
  final _sp = Supabase.instance.client;
  AuthRepository();

  /// ตรวจสอบว่ามี profile แล้วหรือยัง ถ้าไม่มีก็สร้างใหม่
  Future<void> _ensureProfile() async {
    final user = _sp.auth.currentUser;
    if (user == null) return;

    final uid = user.id;
    final email = user.email ?? 'user@example.com';

    // ถ้ายังไม่มี profile → upsert (แทน insert ป้องกัน duplicate)
    await _sp.from('profiles').upsert({
      'id': uid,
      'email': email,
      'display_name': email.split('@').first,
    });
  }

  /// เข้าสู่ระบบด้วย email + password
  Future<void> signIn(String email, String password) async {
    final res = await _sp.auth.signInWithPassword(
      email: email,
      password: password,
    );
    if (res.session == null) {
      throw Exception('ไม่สามารถเข้าสู่ระบบได้');
    }
    await _ensureProfile();
  }

  /// สมัครสมาชิกใหม่
  Future<void> signUp(String email, String password) async {
    final res = await _sp.auth.signUp(
      email: email,
      password: password,
    );

    if (res.user == null) {
      throw Exception('สมัครสมาชิกไม่สำเร็จ');
    }

    // ✅ login ต่อทันที เพื่อสร้าง profile ด้วย
    await signIn(email, password);
  }

  /// ออกจากระบบ
  Future<void> signOut() => _sp.auth.signOut();
}
