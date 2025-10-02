import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../data/payment_method_repository.dart';

class PaymentMethodsPage extends StatefulWidget {
  final String groupId;
  const PaymentMethodsPage({super.key, required this.groupId});

  @override
  State<PaymentMethodsPage> createState() => _PaymentMethodsPageState();
}

class _PaymentMethodsPageState extends State<PaymentMethodsPage> {
  final repo = PaymentMethodRepository();
  bool loading = true;
  List<Map<String, dynamic>> items = [];

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => loading = true);
    try { items = await repo.listByGroup(widget.groupId); }
    catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('โหลดไม่สำเร็จ: $e'))); }
    finally { if (mounted) setState(() => loading = false); }
  }

  void _safeBack() => Navigator.of(context).canPop() ? context.pop() : context.go('/groups/${widget.groupId}');

  Future<void> _addDialog() async {
    final formKey = GlobalKey<FormState>();
    final type = ValueNotifier<String>('bank_transfer');
    final displayC = TextEditingController();
    final accNameC = TextEditingController();
    final accNumC = TextEditingController();
    final noteC = TextEditingController();
    final qrUrlC = TextEditingController();
    bool submitting = false;

    await showDialog(
      context: context,
      barrierDismissible: !submitting,
      builder: (_) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text('เพิ่มช่องทางการชำระ'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                ValueListenableBuilder<String>(
                  valueListenable: type,
                  builder: (_, v, __) => DropdownButtonFormField<String>(
                    value: v,
                    decoration: const InputDecoration(labelText: 'ประเภท'),
                    items: const [
                      DropdownMenuItem(value: 'bank_transfer', child: Text('โอนผ่านธนาคาร')),
                      DropdownMenuItem(value: 'promptpay', child: Text('พร้อมเพย์')),
                      DropdownMenuItem(value: 'cash', child: Text('เงินสด')),
                      DropdownMenuItem(value: 'other', child: Text('อื่น ๆ')),
                    ],
                    onChanged: submitting ? null : (x) => type.value = x ?? 'bank_transfer',
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: displayC,
                  decoration: const InputDecoration(labelText: 'ชื่อที่แสดง (เช่น กรุงไทย / พร้อมเพย์)'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'กรุณากรอกชื่อที่แสดง' : null,
                ),
                const SizedBox(height: 8),
                ValueListenableBuilder<String>(
                  valueListenable: type,
                  builder: (_, v, __) {
                    final isTransfer = v == 'bank_transfer';
                    final isPrompt = v == 'promptpay';
                    if (!isTransfer && !isPrompt) return const SizedBox.shrink();
                    return Column(children: [
                      TextFormField(controller: accNameC, decoration: const InputDecoration(labelText: 'ชื่อบัญชี/ชื่อผู้รับ')),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: accNumC,
                        decoration: InputDecoration(labelText: isPrompt ? 'หมายเลขพร้อมเพย์' : 'เลขที่บัญชี'),
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 8),
                      TextFormField(controller: qrUrlC, decoration: const InputDecoration(labelText: 'ลิงก์รูป QR (ถ้ามี)')),
                    ]);
                  },
                ),
                const SizedBox(height: 8),
                TextFormField(controller: noteC, decoration: const InputDecoration(labelText: 'หมายเหตุ (ถ้ามี)'), maxLines: 2),
              ]),
            ),
          ),
          actions: [
            TextButton(onPressed: submitting ? null : () => Navigator.pop(context), child: const Text('ยกเลิก')),
            FilledButton(
              onPressed: submitting ? null : () async {
                if (!formKey.currentState!.validate()) return;
                setLocal(() => submitting = true);
                try {
                  final item = await repo.add(
                    groupId: widget.groupId,
                    type: type.value,
                    displayName: displayC.text.trim(),
                    accountName: accNameC.text.trim().isEmpty ? null : accNameC.text.trim(),
                    accountNumber: accNumC.text.trim().isEmpty ? null : accNumC.text.trim(),
                    note: noteC.text.trim().isEmpty ? null : noteC.text.trim(),
                    qrUrl: qrUrlC.text.trim().isEmpty ? null : qrUrlC.text.trim(),
                  );
                  if (!mounted) return;
                  Navigator.pop(context);
                  setState(() => items.insert(0, item));
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('เพิ่มช่องทางการชำระสำเร็จ')));
                } catch (e) {
                  if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('เพิ่มไม่สำเร็จ: $e')));
                } finally { if (mounted) setLocal(() => submitting = false); }
              },
              child: submitting
                  ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('บันทึก'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(Map<String, dynamic> item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('ลบช่องทางนี้?'),
        content: Text('ต้องการลบ “${item['display_name']}” ใช่ไหม'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('ยกเลิก')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('ลบ')),
        ],
      ),
    );
    if (ok == true) {
      try { await repo.remove(item['id'] as String); setState(() => items.removeWhere((e) => e['id'] == item['id'])); }
      catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('ลบไม่สำเร็จ: $e'))); }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: _safeBack),
        title: const Text('ช่องทางการชำระเงิน'),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: items.isEmpty
                  ? ListView(children: const [
                      SizedBox(height: 120),
                      Center(child: Text('ยังไม่มีช่องทางการชำระ เพิ่มช่องทางแรกได้เลย')),
                    ])
                  : ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, i) {
                        final it = items[i];
                        final type = (it['type'] ?? 'other') as String;
                        final icon = switch (type) {
                          'bank_transfer' => Icons.account_balance,
                          'promptpay' => Icons.qr_code,
                          'cash' => Icons.payments,
                          _ => Icons.credit_card,
                        };
                        return Card(
                          child: ListTile(
                            leading: Icon(icon),
                            title: Text(it['display_name'] ?? '-'),
                            subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              if ((it['account_name'] ?? '').toString().isNotEmpty) Text('ชื่อบัญชี: ${it['account_name']}'),
                              if ((it['account_number'] ?? '').toString().isNotEmpty) Text('เลข/พร้อมเพย์: ${it['account_number']}'),
                              if ((it['note'] ?? '').toString().isNotEmpty) Text('หมายเหตุ: ${it['note']}'),
                            ]),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => _confirmDelete(it),
                              tooltip: 'ลบ',
                            ),
                          ),
                        );
                      },
                    ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addDialog,
        label: const Text('เพิ่มช่องทาง'),
        icon: const Icon(Icons.add),
      ),
    );
  }
}
