import 'package:flutter/material.dart' hide Text;
import 'text.dart';
import '../core/state.dart';
import '../core/util.dart';
import 'common.dart';

class AccountTab extends StatelessWidget {
  AccountTab({super.key});

  @override
  Widget build(BuildContext context) {
    final c = app.customer, b = app.balance, lim = n(c['credit_limit']);
    return RefreshIndicator(
      onRefresh: app.refresh,
      child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
        Section(
          '${c['name'] ?? 'حسابي'}',
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(b > 0 ? 'المطلوب سداده' : b < 0 ? 'رصيد لصالحك' : 'حسابك متسدد', style: const TextStyle(fontSize: 13)),
            Text(money(b.abs()), style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800, color: b > 0 ? Theme.of(context).colorScheme.error : Colors.green.shade700)),
            if (lim > 0) Padding(padding: const EdgeInsets.only(top: 4), child: Text('حد الائتمان ${money(lim)} · المتاح ${money(lim - b)}')),
          ]),
        ),
        Section(
          'الفواتير',
          app.invoices.isEmpty
              ? const Text('مفيش فواتير')
              : Column(children: [
                  for (final i in app.invoices)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text('${i['number']}${i['type'] == 'return' ? ' (مرتجع)' : ''}'),
                      subtitle: Text(dateOnly('${i['date']}') + (i['type'] == 'sale' && n(i['paid']) < n(i['total']) ? ' · متبقي ${money(n(i['total']) - n(i['paid']))}' : '')),
                      trailing: Text(money(n(i['total'])), style: const TextStyle(fontWeight: FontWeight.w700)),
                      onTap: () => _invoice(context, i['id'] as int),
                    ),
                ]),
        ),
        Section(
          'السدادات',
          app.payments.isEmpty
              ? const Text('مفيش سدادات')
              : Column(children: [
                  for (final p in app.payments) ListTile(dense: true, contentPadding: EdgeInsets.zero, title: Text(money(n(p['amount']))), subtitle: Text(dateOnly('${p['date']}')), trailing: Text({'cash': 'نقدي', 'transfer': 'تحويل', 'cheque': 'شيك'}['${p['method']}'] ?? '')),
                ]),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: OutlinedButton.icon(
            onPressed: () async {
              final ok = await showDialog<bool>(context: context, builder: (d) => AlertDialog(title: const Text('تسجيل الخروج'), content: const Text('متأكد؟'), actions: [TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('لا')), FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('أيوه'))]));
              if (ok == true) await app.logout();
            },
            icon: const Icon(Icons.logout),
            label: const Text('تسجيل الخروج'),
          ),
        ),
      ]),
    );
  }

  Future<void> _invoice(BuildContext context, int id) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => FutureBuilder<J>(
        future: app.invoice(id),
        builder: (ctx, s) {
          if (s.connectionState != ConnectionState.done) return const SizedBox(height: 220, child: Center(child: CircularProgressIndicator()));
          if (s.hasError) return const SizedBox(height: 220, child: Center(child: Text('تفاصيل الفاتورة محتاجة اتصال بالإنترنت')));
          final i = s.data!;
          return ListView(shrinkWrap: true, padding: const EdgeInsets.all(16), children: [
            Text('فاتورة ${i['number']}', style: Theme.of(ctx).textTheme.titleLarge),
            Text(dateOnly('${i['date']}')),
            const Divider(),
            for (final l in (i['lines'] as List)) ListTile(dense: true, title: Text('${l['name']}'), subtitle: Text('${qty(n(l['qty']))} × ${money(n(l['price']))}'), trailing: Text(money(n(l['qty']) * n(l['price'])))),
            const Divider(),
            _r('الإجمالي قبل الخصم', money(n(i['subtotal']))),
            if (n(i['discount']) > 0) _r('الخصم', money(n(i['discount']))),
            if (n(i['tax']) > 0) _r('الضريبة', money(n(i['tax']))),
            _r('الصافي', money(n(i['total'])), bold: true),
            _r('المدفوع', money(n(i['paid']))),
            _r('المتبقي', money(n(i['total']) - n(i['paid'])), bold: true),
          ]);
        },
      ),
    );
  }

  Widget _r(String a, String b, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(a), Text(b, style: TextStyle(fontWeight: bold ? FontWeight.w800 : null))]),
      );
}
