import 'package:flutter/material.dart';
import '../../groups/data/group_repository.dart';
import '../data/expense_repository.dart';
import '../data/settlement_repository.dart';
import '../domain/simplify.dart';

class SettleUpPage extends StatefulWidget {
  final String groupId;
  const SettleUpPage({super.key, required this.groupId});

  @override
  State<SettleUpPage> createState() => _SettleUpPageState();
}

class _SettleUpPageState extends State<SettleUpPage> {
  final grpRepo = GroupRepository();
  final expRepo = ExpenseRepository();
  final setRepo = SettlementRepository();
  List<Map<String, dynamic>> members = [];
  List<Map<String, dynamic>> expenses = [];
  String currency = 'THB';
  bool loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => loading = true);
    try {
      final g = await grpRepo.groupInfo(widget.groupId);
      currency = (g['default_currency'] ?? 'THB') as String;
      members = await grpRepo.members(widget.groupId);
      expenses = await expRepo.listExpenses(widget.groupId);
    } finally { if (mounted) setState(() => loading = false); }
  }

  String _nameOf(String userId) {
    final m = members.firstWhere((e) => e['user_id'] == userId, orElse: () => {});
    final prof = (m['profiles'] ?? {}) as Map<String, dynamic>;
    return (prof['display_name'] ?? prof['email'] ?? userId) as String;
  }

  Map<String, double> _balances() {
    final map = <String, double>{};
    for (final m in members) { map[m['user_id']] = 0.0; }
    for (final e in expenses) {
      final amount = (e['amount'] as num).toDouble();
      final payer = e['payer_id'] as String;
      map[payer] = (map[payer] ?? 0) + amount;
      final splits = (e['expense_splits'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      for (final s in splits) {
        final u = s['user_id'] as String;
        final share = (s['share_amount'] as num).toDouble();
        map[u] = (map[u] ?? 0) - share;
      }
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ชำระหนี้')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Builder(builder: (_) {
              final transfers = simplifyDebts(_balances());
              if (transfers.isEmpty) {
                return const Center(child: Text('ทุกอย่างถูกชำระเรียบร้อยแล้ว 🎉'));
              }
              return Column(children: [
                Expanded(
                  child: ListView.builder(
                    itemCount: transfers.length,
                    itemBuilder: (_, i) {
                      final t = transfers[i];
                      return Card(
                        child: ListTile(
                          leading: const Icon(Icons.payment),
                          title: Text('${_nameOf(t.fromUserId)} → ${_nameOf(t.toUserId)}'),
                          trailing: Text('$currency ${t.amount.toStringAsFixed(2)}'),
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: FilledButton.icon(
                    onPressed: () async {
                      for (final t in transfers) {
                        await setRepo.recordSettlement(
                          groupId: widget.groupId,
                          fromUserId: t.fromUserId,
                          toUserId: t.toUserId,
                          amount: t.amount,
                          currency: currency,
                          note: 'Auto-simplified',
                        );
                      }
                      if (mounted) Navigator.pop(context);
                    },
                    icon: const Icon(Icons.check),
                    label: const Text('บันทึกการชำระ'),
                  ),
                )
              ]);
            }),
    );
  }
}
