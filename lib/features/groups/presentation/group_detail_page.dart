import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/format.dart';
import '../../expenses/data/expense_repository.dart';
import '../data/group_repository.dart';

class GroupDetailPage extends StatefulWidget {
  final String groupId;
  const GroupDetailPage({super.key, required this.groupId});

  @override
  State<GroupDetailPage> createState() => _GroupDetailPageState();
}

class _GroupDetailPageState extends State<GroupDetailPage> {
  final grpRepo = GroupRepository();
  final expRepo = ExpenseRepository();
  Map<String, dynamic>? group;
  List<Map<String, dynamic>> members = [];
  List<Map<String, dynamic>> expenses = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    try {
      group = await grpRepo.groupInfo(widget.groupId);
      members = await grpRepo.members(widget.groupId);
      expenses = await expRepo.listExpenses(widget.groupId);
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

  String _nameOf(String userId) {
  final m = members.firstWhere(
    (e) => e['user_id'] == userId,
    orElse: () => {},
  );

  final profRaw = m['profiles'];
  final prof = (profRaw is Map) ? Map<String, dynamic>.from(profRaw) : {};

  return (prof['display_name'] ?? prof['email'] ?? userId) as String;
}


  String _formatDate(dynamic d) {
    if (d == null) return '-';
    final s = d.toString();
    return s.length >= 10 ? s.substring(0, 10) : s; // YYYY-MM-DD
  }

  Map<String, double> _computeBalances() {
    final map = <String, double>{};
    for (final m in members) {
      map[m['user_id']] = 0.0;
    }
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
    final currency = group?['default_currency'] ?? 'THB';

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _safeBack,
          tooltip: 'กลับหน้าหลัก',
        ),
        title: Text(group == null ? 'กลุ่ม' : group!['name'] as String),
        actions: [
          IconButton(
            onPressed: () => context.push('/groups/${widget.groupId}/invite'),
            icon: const Icon(Icons.link),
            tooltip: 'เชิญเพื่อน',
          ),
          IconButton(
            onPressed: () => context.push('/groups/${widget.groupId}/add'),
            icon: const Icon(Icons.add),
            tooltip: 'เพิ่มค่าใช้จ่าย',
          ),
          IconButton(
            onPressed: () => context.push('/groups/${widget.groupId}/settle'),
            icon: const Icon(Icons.swap_horiz),
            tooltip: 'ชำระหนี้',
          ),
          IconButton(
            onPressed: () => context.push('/groups/${widget.groupId}/payments'),
            icon: const Icon(Icons.account_balance_wallet),
            tooltip: 'ช่องทางการชำระ',
),

        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  const Text('สมาชิก', style: TextStyle(fontWeight: FontWeight.bold)),
                  Wrap(
                    spacing: 8,
                    children: [for (final m in members) Chip(label: Text(_nameOf(m['user_id'])))],
                  ),
                  const SizedBox(height: 12),
                  const Text('ยอดคงเหลือสุทธิ', style: TextStyle(fontWeight: FontWeight.bold)),
                  Card(
                    child: Column(
                      children: _computeBalances().entries.map((e) {
                        final name = _nameOf(e.key);
                        final v = e.value;
                        final color = v >= 0 ? Colors.green : Colors.red;
                        return ListTile(
                          title: Text(name),
                          trailing: Text(
                            money(v, symbol: '$currency '),
                            style: TextStyle(color: color, fontWeight: FontWeight.w600),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text('ค่าใช้จ่าย', style: TextStyle(fontWeight: FontWeight.bold)),
                  for (final e in expenses)
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.receipt_long),
                        title: Text(e['description']),
                        subtitle: Text('${_nameOf(e['payer_id'])} • ${_formatDate(e['expense_date'])}'),
                        trailing: Text(money((e['amount'] as num).toDouble(), symbol: '$currency ')),
                      ),
                    ),
                  const SizedBox(height: 80),
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/groups/${widget.groupId}/add'),
        label: const Text('เพิ่มค่าใช้จ่าย'),
        icon: const Icon(Icons.add),
      ),
    );
  }
}
