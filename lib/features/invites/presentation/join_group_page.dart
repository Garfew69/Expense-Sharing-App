import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class JoinGroupPage extends StatefulWidget {
  const JoinGroupPage({super.key});

  @override
  State<JoinGroupPage> createState() => _JoinGroupPageState();
}

class _JoinGroupPageState extends State<JoinGroupPage> {
  final codeC = TextEditingController();
  bool loading = false;

  Future<void> _join() async {
    final inviteCode = codeC.text.trim().toUpperCase();
    if (inviteCode.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('กรุณากรอกโค้ดเชิญ')),
      );
      return;
    }

    setState(() => loading = true);
    final supa = Supabase.instance.client;

    try {
      
      final nowIso = DateTime.now().toUtc().toIso8601String();
      final invite = await supa
          .from('invites')
          .select('id, group_id, code, expires_at')
          .eq('code', inviteCode)
          .gt('expires_at', nowIso)
          .maybeSingle();

      if (invite == null) {
        throw Exception('โค้ดไม่ถูกต้องหรือหมดอายุแล้ว');
      }

      final gid = invite['group_id'] as String;
      final uid = supa.auth.currentUser!.id;

      
      final existed = await supa
          .from('group_members')
          .select('user_id')
          .eq('group_id', gid)
          .eq('user_id', uid)
          .maybeSingle();

      if (existed != null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('คุณเป็นสมาชิกกลุ่มนี้อยู่แล้ว')),
        );
        context.go('/groups/$gid');
        return;
      }

      
      await supa.from('group_members').insert({
        'group_id': gid,
        'user_id': uid,
        'role': 'member',
      });

      
      await supa.from('invites').delete().eq('id', invite['id']);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('เข้าร่วมกลุ่มสำเร็จ')),
      );
      context.go('/groups/$gid');
    } on PostgrestException catch (e) {
      
      final details = (e.details ?? '').toString().toLowerCase();
      final message = (e.message ?? '').toString().toLowerCase();

      String msg = e.message ?? 'เข้าร่วมไม่สำเร็จ';
      if (e.code == '42501') {
        msg = 'เข้าร่วมไม่สำเร็จ: ไม่มีสิทธิ์ (RLS/Policy)';
      } else if (details.contains('unique') ||
          message.contains('duplicate') ||
          message.contains('already exists')) {
        msg = 'คุณเป็นสมาชิกกลุ่มนี้อยู่แล้ว';
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('เกิดข้อผิดพลาด: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void _safeBack() {
    if (Navigator.of(context).canPop()) {
      context.pop();
    } else {
      context.go('/'); 
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _safeBack,
          tooltip: 'กลับ',
        ),
        title: const Text('เข้าร่วมกลุ่มด้วยโค้ด'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Card(
            margin: const EdgeInsets.all(16),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'กรอกโค้ดเชิญ 8 ตัวอักษร',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: codeC,
                    textCapitalization: TextCapitalization.characters,
                    maxLength: 8,
                    decoration: const InputDecoration(
                      labelText: 'โค้ดเชิญ',
                      prefixIcon: Icon(Icons.vpn_key),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: loading ? null : _join,
                      icon: const Icon(Icons.login),
                      label: Text(loading ? 'กำลังเข้าร่วม...' : 'เข้าร่วมกลุ่ม'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
