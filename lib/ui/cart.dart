import 'package:flutter/material.dart' hide Text;
import 'text.dart';
import '../core/state.dart';
import '../core/util.dart';
import 'common.dart';

class CartTab extends StatefulWidget {
  final VoidCallback onOrdered;
  const CartTab({super.key, required this.onOrdered});
  @override
  State<CartTab> createState() => _CartTabState();
}

class _CartTabState extends State<CartTab> {
  final notes = TextEditingController();
  bool busy = false;

  Future<void> _send() async {
    setState(() => busy = true);
    J? r;
    final ok = await guard(context, () async => r = await app.placeOrder(notes.text));
    if (!mounted) return;
    setState(() => busy = false);
    if (ok && r != null) {
      notes.clear();
      await showDialog(
        context: context,
        builder: (d) => AlertDialog(
          title: const Text('تم إرسال الطلب ✓'),
          content: Text('رقم الطلب #${r!['orderId']}\nالإجمالي ${money(n(r!['total']))}\n${r!['assigned'] == true ? 'وصل لمندوب منطقتك وهيتواصل معاك.' : 'لسه مفيش مندوب متحدد لمنطقتك. الإدارة هتتواصل معاك.'}'),
          actions: [FilledButton(onPressed: () => Navigator.pop(d), child: const Text('تمام'))],
        ),
      );
      widget.onOrdered();
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = app.cart.entries.where((e) => e.value > 0 && app.product(e.key) != null).toList();
    if (items.isEmpty) return const Center(child: Text('السلة فاضية. اختار منتجات من صفحة المنتجات.'));
    return ListView(padding: const EdgeInsets.only(bottom: 24), children: [
      for (final e in items)
        Builder(builder: (_) {
          final p = app.product(e.key)!;
          return Card(
            margin: const EdgeInsets.fromLTRB(12, 4, 12, 4),
            child: ListTile(
              title: Text('${p['name']}'),
              subtitle: Text('${money(n(p['price']))} × ${qty(e.value)} = ${money(n(p['price']) * e.value)}'),
              trailing: QtyStepper(value: e.value, onChanged: (v) => app.setQty(e.key, v)),
            ),
          );
        }),
      Padding(
        padding: const EdgeInsets.all(12),
        child: TextField(controller: notes, decoration: InputDecoration(labelText: tr('ملاحظات للمندوب (اختياري)'), border: OutlineInputBorder())),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text('إجمالي الطلب', style: TextStyle(fontWeight: FontWeight.w700)),
          Text(money(app.cartTotal), style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
        ]),
      ),
      const Padding(padding: EdgeInsets.fromLTRB(16, 4, 16, 0), child: Text('السعر النهائي بيتأكد وقت التسليم. الدفع للمندوب عند الاستلام أو يتسجّل على حسابك.', style: TextStyle(fontSize: 12))),
      Padding(
        padding: const EdgeInsets.all(12),
        child: FilledButton.icon(onPressed: busy ? null : _send, icon: const Icon(Icons.send), label: Padding(padding: const EdgeInsets.all(10), child: Text(busy ? 'جاري الإرسال...' : 'إرسال الطلب'))),
      ),
      TextButton(onPressed: () async { for (final e in items) { await app.setQty(e.key, 0); } }, child: const Text('تفريغ السلة')),
    ]);
  }
}

class OrdersTab extends StatelessWidget {
  final VoidCallback onReorder;
  const OrdersTab({super.key, required this.onReorder});

  @override
  Widget build(BuildContext context) {
    final orders = app.orders;
    return RefreshIndicator(
      onRefresh: app.refresh,
      child: orders.isEmpty
          ? ListView(children: const [Padding(padding: EdgeInsets.all(48), child: Center(child: Text('لسه معملتش طلبات')))])
          : ListView(padding: const EdgeInsets.only(bottom: 24), children: [
              for (final o in orders)
                Card(
                  margin: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                  child: ListTile(
                    title: Text('طلب #${o['id']} · ${money(n(o['total']))}'),
                    subtitle: Text(dateTime('${o['created_at']}')),
                    trailing: Chip(label: Text(orderStatus[o['status']] ?? '${o['status']}'), labelStyle: TextStyle(color: statusColor(context, '${o['status']}'), fontWeight: FontWeight.w700)),
                    onTap: () => _details(context, o),
                  ),
                ),
            ]),
    );
  }

  void _details(BuildContext context, J o) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => ListView(shrinkWrap: true, padding: const EdgeInsets.all(16), children: [
        Text('طلب #${o['id']}', style: Theme.of(ctx).textTheme.titleLarge),
        Text('${orderStatus[o['status']] ?? o['status']} · ${dateTime('${o['created_at']}')}'),
        const Divider(),
        for (final i in (o['items'] as List)) ListTile(dense: true, title: Text('${i['name']}'), subtitle: Text('${qty(n(i['qty']))} × ${money(n(i['price']))}'), trailing: Text(money(n(i['qty']) * n(i['price'])))),
        if ('${o['notes'] ?? ''}'.isNotEmpty) Text('ملاحظات: ${o['notes']}'),
        const SizedBox(height: 8),
        if ('${o['status']}' == 'new')
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: OutlinedButton.icon(
              onPressed: () async {
                final ok = await guard(ctx, () => app.cancelOrder(o['id'] as int), ok: 'تم إلغاء الطلب');
                if (ok && ctx.mounted) Navigator.pop(ctx);
              },
              icon: const Icon(Icons.cancel_outlined),
              label: const Text('إلغاء الطلب'),
            ),
          ),
        FilledButton.icon(
          onPressed: () async {
            final n0 = await app.reorder(o);
            if (ctx.mounted) Navigator.pop(ctx);
            if (context.mounted) snack(context, n0 > 0 ? 'اتضافت $n0 أصناف للسلة' : 'الأصناف دي مش متاحة دلوقتي');
            if (n0 > 0) onReorder();
          },
          icon: const Icon(Icons.replay),
          label: const Text('إعادة الطلب'),
        ),
      ]),
    );
  }
}
