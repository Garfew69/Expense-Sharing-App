import 'dart:math';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class InvitePage extends StatefulWidget {
  final String groupId;
  const InvitePage({super.key, required this.groupId});

  @override
  State<InvitePage> createState() => _InvitePageState();
}

class _InvitePageState extends State<InvitePage> {
  String? code;
  DateTime? expiresAt;
  bool loading = false;

  String _genCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rnd = Random.secure();
    return List.generate(8, (_) => chars[rnd.nextInt(chars.length)]).join();
  }

  Future<void> _createInvite() async {
    setState(() => loading = true);
    try {
      final c = _genCode();
      final exp = DateTime.now().add(const Duration(days: 7));

      final res = await Supabase.instance.client
          .from('invites')
          .insert({
            'group_id': widget.groupId,
            'code': c,
            'expires_at': exp.toIso8601String(),
          })
          .select('code, expires_at')
          .single();

      final data = Map<String, dynamic>.from(res);

      setState(() {
        code = data['code'] as String?;
        expiresAt = DateTime.tryParse(data['expires_at'] as String? ?? '');
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('สร้างโค้ดเชิญสำเร็จ')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('สร้างโค้ดเชิญไม่สำเร็จ: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _copy() async {
    final c = code;
    if (c == null) return;

    await Clipboard.setData(ClipboardData(text: c));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('คัดลอกโค้ดเชิญแล้ว')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasCode = code != null;
    final subtitle = hasCode
        ? 'โค้ดเชิญ: $code'
        : 'สร้างโค้ดเชิญแบบใช้ครั้งเดียว อายุ 7 วัน';
    final expText = (expiresAt != null)
        ? 'หมดอายุ: ${expiresAt!.toLocal().toString().substring(0, 16)}'
        : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('เชิญเพื่อนเข้ากลุ่ม'),
        leading: BackButton(onPressed: () => context.pop()),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Card(
            margin: const EdgeInsets.all(16),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.person_add_alt_1, size: 56, color: Colors.teal),
                  const SizedBox(height: 12),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                    textAlign: TextAlign.center,
                  ),
                  if (expText != null) ...[
                    const SizedBox(height: 4),
                    Text(expText, style: const TextStyle(color: Colors.black54)),
                  ],
                  const SizedBox(height: 16),

                  if (hasCode)
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: TextEditingController(text: code),
                            readOnly: true,
                            decoration: const InputDecoration(
                              labelText: 'โค้ดเชิญ',
                              prefixIcon: Icon(Icons.key),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filledTonal(
                          onPressed: _copy,
                          tooltip: 'คัดลอก',
                          icon: const Icon(Icons.copy),
                        ),
                      ],
                    ),

                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: loading ? null : _createInvite,
                      icon: const Icon(Icons.link),
                      label: Text(
                        loading
                            ? 'กำลังสร้าง...'
                            : (hasCode ? 'สร้างโค้ดใหม่' : 'สร้างโค้ดเชิญ'),
                      ),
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
