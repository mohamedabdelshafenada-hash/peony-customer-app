import 'package:flutter/material.dart';

typedef J = Map<String, dynamic>;

/// خطأ بيتعرض للمندوب كما هو (تحقق من البيانات أو الموقع)
class AppError implements Exception {
  final String message;
  AppError(this.message);
  @override
  String toString() => message;
}

/// السيرفر بيرجّع الأرقام العشرية (numeric) كنصوص، فبنحوّلها بأمان
double n(dynamic v) {
  if (v == null) return 0;
  if (v is num) return v.toDouble();
  return double.tryParse('$v') ?? 0;
}

String money(num v) {
  final neg = v < 0;
  final s = v.abs().toStringAsFixed(2);
  final parts = s.split('.');
  final g = parts[0].replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');
  final dec = parts[1] == '00' ? '' : '.${parts[1]}';
  return '${neg ? '-' : ''}$g$dec ج.م';
}

String qty(num v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

/// بيحوّل كمية بالوحدات لنص "٣ كرتونة + ٥"
String cartonsText(double q, double pack, String packName) {
  if (pack <= 1) return qty(q);
  final c = (q / pack).floor();
  final r = q - c * pack;
  return r == 0 ? '$c $packName' : '$c $packName + ${qty(r)}';
}

Color? hexColor(dynamic v) {
  if (v is! String || !RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(v)) return null;
  return Color(int.parse('FF${v.substring(1)}', radix: 16));
}

String hhmm(String? iso) {
  if (iso == null) return '—';
  final d = DateTime.tryParse(iso)?.toLocal();
  if (d == null) return '—';
  String t(int x) => x.toString().padLeft(2, '0');
  return '${t(d.hour)}:${t(d.minute)}';
}

String ymd(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
