import 'package:intl/intl.dart';

String money(num v, {String symbol = '', String locale = 'th_TH'}) {
  final f = NumberFormat.currency(locale: locale, symbol: symbol, decimalDigits: 2);
  return f.format(v);
}
