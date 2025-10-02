import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../groups/data/group_repository.dart';
import '../data/expense_repository.dart';
import '../data/attachment_repository.dart';

class AddExpensePage extends StatefulWidget {
  final String groupId;
  const AddExpensePage({super.key, required this.groupId});

  @override
  State<AddExpensePage> createState() => _AddExpensePageState();
}

class _AddExpensePageState extends State<AddExpensePage> {
  final descC = TextEditingController();
  final amtC = TextEditingController();
  String currency = 'THB';
  DateTime date = DateTime.now();
  List<Map<String, dynamic>> members = [];
  final repo = ExpenseRepository();
  final attachRepo = AttachmentRepository();
  File? receiptFile;

  @override
  void initState() {
    super.initState();
    _loadMembers();
  }

  Future<void> _loadMembers() async {
    final db = Supabase.instance.client;
    final res = await db
        .from('group_members')
        .select('user_id, profiles(display_name, email)')
        .eq('group_id', widget.groupId);

    setState(() {
      members = (res as List).map((e) => {
            'user_id': e['user_id'],
            'name': (e['profiles']?['display_name'] ??
                    e['profiles']?['email'] ??
                    'ผู้ใช้') as String,
            'included': true,
            'share': 0.0,
          }).toList();
    });
  }

  void _recalcEqual() {
    final total = double.tryParse(amtC.text) ?? 0;
    final included = members.where((m) => m['included'] == true).toList();
    final per = included.isEmpty ? 0 : (total / included.length);
    for (final m in members) {
      m['share'] = m['included'] ? double.parse(per.toStringAsFixed(2)) : 0.0;
    }
    setState(() {});
  }

  Future<void> _pickReceipt() async {
    final picker = ImagePicker();
    final img = await picker.pickImage(source: ImageSource.camera);
    if (img != null) setState(() => receiptFile = File(img.path));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('เพิ่มค่าใช้จ่าย')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                TextField(
                  controller: descC,
                  decoration: const InputDecoration(
                    labelText: 'รายละเอียด',
                    prefixIcon: Icon(Icons.description),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amtC,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'จำนวนเงิน',
                    prefixIcon: Icon(Icons.attach_money),
                  ),
                  onChanged: (_) => _recalcEqual(),
                ),
                const SizedBox(height: 8),
                Row(children: [
                  OutlinedButton.icon(
                    onPressed: _pickReceipt,
                    icon: const Icon(Icons.camera_alt),
                    label: const Text('แนบใบเสร็จ'),
                  ),
                  const SizedBox(width: 12),
                  if (receiptFile != null)
                    const Row(children: [
                      Icon(Icons.check_circle, color: Colors.green),
                      SizedBox(width: 6),
                      Text('แนบแล้ว'),
                    ]),
                ]),
              ]),
            ),
          ),
          const SizedBox(height: 8),
          const Text('แบ่งเท่ากันกับสมาชิกที่เลือก'),
          Card(
            child: ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: members.length,
              itemBuilder: (_, i) {
                final m = members[i];
                return CheckboxListTile(
                  title: Text('${m['name']} - ${m['share']} $currency'),
                  value: m['included'] as bool,
                  onChanged: (v) {
                    members[i]['included'] = v ?? true;
                    _recalcEqual();
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () async {
              final uid = Supabase.instance.client.auth.currentUser!.id;
              final splits = members
                  .where((m) => m['included'] == true)
                  .map((m) => {
                        'user_id': m['user_id'],
                        'share_amount': m['share'] as double
                      })
                  .toList();

              final exp = await repo.addExpense(
                groupId: widget.groupId,
                description: descC.text.trim(),
                amount: double.tryParse(amtC.text) ?? 0,
                currency: currency,
                payerId: uid,
                expenseDate: date,
                splits: splits,
              );

              if (receiptFile != null) {
                await attachRepo.uploadReceipt(
                  groupId: widget.groupId,
                  expenseId: exp['id'] as String,
                  file: receiptFile!,
                );
              }

              if (mounted) Navigator.of(context).pop();
            },
            icon: const Icon(Icons.save),
            label: const Text('บันทึก'),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
