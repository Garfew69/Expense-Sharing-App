class Transfer {
  final String fromUserId;
  final String toUserId;
  final double amount;
  Transfer(this.fromUserId, this.toUserId, this.amount);
}

/// ย่อเครือข่ายหนี้ให้เป็นชุดโอนน้อยครั้งที่สุดแบบง่าย ๆ
List<Transfer> simplifyDebts(Map<String, double> balances) {
  final ids = balances.keys.toList();
  final amounts = ids.map((k) => balances[k]!.toDouble()).toList();

  int argMax(List<double> a) =>
      a.indexed.reduce((x, y) => x.$2 >= y.$2 ? x : y).$1;
  int argMin(List<double> a) =>
      a.indexed.reduce((x, y) => x.$2 <= y.$2 ? x : y).$1;

  const eps = 0.005; // ทน error หน่วยสตางค์
  final transfers = <Transfer>[];

  while (true) {
    final ci = argMax(amounts); // เจ้าหนี้มากสุด
    final di = argMin(amounts); // ลูกหนี้มากสุด (ค่าติดลบ)
    if (amounts[ci].abs() < eps && amounts[di].abs() < eps) break;

    final pay = amounts[ci].abs() < amounts[di].abs() ? amounts[ci] : -amounts[di];
    if (pay <= eps) break;

    amounts[ci] -= pay;
    amounts[di] += pay;

    transfers.add(
      Transfer(ids[di], ids[ci], double.parse(pay.toStringAsFixed(2))),
    );
  }
  return transfers;
}
