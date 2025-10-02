import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../auth/data/auth_repository.dart';
import '../data/group_repository.dart';

class GroupListPage extends StatefulWidget {
  const GroupListPage({super.key});
  @override
  State<GroupListPage> createState() => _GroupListPageState();
}

class _GroupListPageState extends State<GroupListPage> {
  final repo = GroupRepository();
  List<Map<String, dynamic>> groups = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    try {
      groups = await repo.myGroups();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('โหลดกลุ่มไม่สำเร็จ: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _createGroupDialog() async {
    final formKey = GlobalKey<FormState>();
    final nameC = TextEditingController();
    bool submitting = false;

    await showDialog(
      context: context,
      barrierDismissible: !submitting,
      builder: (_) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text('สร้างกลุ่มใหม่'),
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: nameC,
              decoration: const InputDecoration(labelText: 'ชื่อกลุ่ม'),
              autofocus: true,
              maxLength: 40,
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'กรุณากรอกชื่อกลุ่ม';
                if (v.trim().length < 2) return 'ชื่อกลุ่มต้องยาวอย่างน้อย 2 ตัวอักษร';
                return null;
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: submitting ? null : () => Navigator.pop(context),
              child: const Text('ยกเลิก'),
            ),
            FilledButton(
              onPressed: submitting
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setLocal(() => submitting = true);
                      try {
                        final g = await repo.createGroup(nameC.text.trim());
                        if (!mounted) return;
                        Navigator.pop(context); 
                        context.go('/groups/${g['id']}'); 
                      } catch (e) {
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('สร้างกลุ่มไม่สำเร็จ: $e')),
                          );
                        }
                      } finally {
                        if (mounted) setLocal(() => submitting = false);
                      }
                    },
              child: submitting
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('สร้าง'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('กลุ่มของฉัน'),
        actions: [
          IconButton(
            onPressed: () => context.push('/join'),
            icon: const Icon(Icons.vpn_key),
            tooltip: 'เข้าร่วมด้วยโค้ด',
          ),
          IconButton(
            onPressed: _createGroupDialog,
            icon: const Icon(Icons.add),
            tooltip: 'สร้างกลุ่ม',
          ),
          IconButton(
            onPressed: () async {
              await AuthRepository().signOut();
            },
            icon: const Icon(Icons.logout),
            tooltip: 'ออกจากระบบ',
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : groups.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('ยังไม่มีกลุ่ม เริ่มต้นเลย'),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: _createGroupDialog,
                          icon: const Icon(Icons.group_add),
                          label: const Text('สร้างกลุ่มใหม่'),
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: () => context.push('/join'),
                          icon: const Icon(Icons.vpn_key),
                          label: const Text('เข้าร่วมด้วยโค้ด'),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    children: [
                      const SizedBox(height: 8),
                      for (final g in groups)
                        Card(
                          child: ListTile(
                            title: Text(g['name'] ?? 'กลุ่ม'),
                            subtitle: Text(
                                'สกุลเงิน: ${g['default_currency'] ?? 'THB'}'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => context.push('/groups/${g['id']}'),
                          ),
                        ),
                      const SizedBox(height: 80),
                    ],
                  ),
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createGroupDialog,
        label: const Text('สร้างกลุ่มใหม่'),
        icon: const Icon(Icons.group_add),
      ),
    );
  }
}
