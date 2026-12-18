import 'dart:convert';
import 'package:flutter/material.dart' hide Text;
import 'text.dart';
import '../core/api.dart';
import '../core/state.dart';
import '../core/util.dart';

void snack(BuildContext c, String m, {bool bad = false}) {
  ScaffoldMessenger.of(c)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(m), backgroundColor: bad ? Theme.of(c).colorScheme.error : null, behavior: SnackBarBehavior.floating));
}

Future<bool> guard(BuildContext c, Future<void> Function() f, {String? ok}) async {
  try {
    await f();
    if (ok != null && c.mounted) snack(c, ok);
    return true;
  } on AppError catch (e) {
    if (c.mounted) snack(c, e.message, bad: true);
  } on ApiError catch (e) {
    if (c.mounted) snack(c, e.message, bad: true);
  } on NetworkError {
    if (c.mounted) snack(c, 'مفيش اتصال بالإنترنت', bad: true);
  } catch (e) {
    if (c.mounted) snack(c, 'حصل خطأ: $e', bad: true);
  }
  return false;
}

/// صورة من رابط أو من data URL (اللي بترفعه لوحة التحكم)
Widget imageFrom(String? src, {double? height, BoxFit fit = BoxFit.cover}) {
  Widget ph() => Container(height: height, color: Colors.black12, child: const Center(child: Icon(Icons.eco, size: 36)));
  if (src == null || src.isEmpty) return ph();
  try {
    if (src.startsWith('data:')) return Image.memory(base64Decode(src.substring(src.indexOf(',') + 1)), height: height, width: double.infinity, fit: fit);
    return Image.network(src, height: height, width: double.infinity, fit: fit, errorBuilder: (_, __, ___) => ph());
  } catch (_) {
    return ph();
  }
}

const orderStatus = {'new': 'جديد', 'preparing': 'جاري التجهيز', 'delivered': 'تم التسليم', 'cancelled': 'ملغي'};

Color statusColor(BuildContext c, String s) => switch (s) {
      'delivered' => Colors.green.shade700,
      'cancelled' => Theme.of(c).colorScheme.error,
      'preparing' => Colors.orange.shade800,
      _ => Theme.of(c).colorScheme.primary,
    };

String dateTime(String? iso) {
  final d = iso == null ? null : DateTime.tryParse(iso)?.toLocal();
  if (d == null) return '—';
  return '${ymd(d)} ${hhmm(iso)}';
}

/// شعار الشركة (من لوحة التحكم) أو أيقونة افتراضية
Widget brandMark(BuildContext c, {String key = 'ui.image.customer_login', IconData icon = Icons.eco, double size = 72}) {
  final s = '${app.settings[key] ?? ''}'.isNotEmpty ? '${app.settings[key]}' : '${app.settings['brand.logo_url'] ?? ''}';
  if (s.isEmpty) return Icon(icon, size: size, color: Theme.of(c).colorScheme.primary);
  return SizedBox(height: size * 1.4, child: imageFrom(s, height: size * 1.4, fit: BoxFit.contain));
}

String dateOnly(String? v) => v == null ? '—' : (v.length >= 10 ? v.substring(0, 10) : v);

class Section extends StatelessWidget {
  final String title;
  final Widget child;
  const Section(this.title, this.child, {super.key});
  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.fromLTRB(12, 6, 12, 6),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            child,
          ]),
        ),
      );
}

class QtyStepper extends StatelessWidget {
  final double value;
  final double step;
  final ValueChanged<double> onChanged;
  const QtyStepper({super.key, required this.value, required this.onChanged, this.step = 1});
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(visualDensity: VisualDensity.compact, onPressed: value <= 0 ? null : () => onChanged((value - step).clamp(0, 1e9)), icon: const Icon(Icons.remove_circle_outline)),
        SizedBox(width: 34, child: Text(qty(value), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700))),
        IconButton(visualDensity: VisualDensity.compact, onPressed: () => onChanged(value + step), icon: const Icon(Icons.add_circle_outline)),
      ]);
}
