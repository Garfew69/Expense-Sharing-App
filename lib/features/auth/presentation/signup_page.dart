import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../data/auth_repository.dart';

class SignUpPage extends StatefulWidget {
  const SignUpPage({super.key});
  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> {
  final emailC = TextEditingController();
  final passC = TextEditingController();
  final pass2C = TextEditingController();
  bool loading = false;
  final repo = AuthRepository();

  Future<void> _submit() async {
    if (passC.text != pass2C.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('รหัสผ่านไม่ตรงกัน')),
      );
      return;
    }
    setState(() => loading = true);
    try {
      await repo.signUp(emailC.text.trim(), passC.text.trim());
      if (!mounted) return;

      // ถ้าเปิดยืนยันอีเมลไว้ จะแจ้งให้ไปกดยืนยันก่อน
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('สมัครสำเร็จ! ถ้าเปิดยืนยันอีเมล โปรดยืนยันก่อนเข้าสู่ระบบ'),
      ));
      context.go('/login'); // กลับไปหน้าเข้าสู่ระบบ
    } catch (e) {
      if (mounted) {
        final msg = e.toString().contains('email_not_confirmed')
            ? 'กรุณายืนยันอีเมลก่อนเข้าสู่ระบบ'
            : 'สมัครสมาชิกไม่สำเร็จ: $e';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('สมัครสมาชิก')),
      body: Center(
        child: SingleChildScrollView(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Card(
              margin: const EdgeInsets.all(16),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  TextField(
                    controller: emailC,
                    decoration: const InputDecoration(
                      labelText: 'อีเมล',
                      prefixIcon: Icon(Icons.email),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: passC,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'รหัสผ่าน',
                      prefixIcon: Icon(Icons.lock),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: pass2C,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'ยืนยันรหัสผ่าน',
                      prefixIcon: Icon(Icons.lock_outline),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: loading ? null : _submit,
                      child: Text(loading ? 'กำลังสมัคร...' : 'สมัครสมาชิก'),
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.go('/login'),
                    child: const Text('กลับไปหน้าเข้าสู่ระบบ'),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
