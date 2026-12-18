import 'package:flutter/material.dart' hide Text;
import 'text.dart';
import '../core/state.dart';
import '../core/util.dart';
import 'account.dart';
import 'cart.dart';
import 'services.dart';
import 'common.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int tab = 0;

  void goTab(int i) => setState(() => tab = i);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (context, _) => Scaffold(
          appBar: AppBar(
            title: Text(app.brandName),
            actions: [
              if (!app.online) const Padding(padding: EdgeInsets.symmetric(horizontal: 6), child: Chip(label: Text('أوفلاين'), avatar: Icon(Icons.cloud_off, size: 16))),
              IconButton(onPressed: app.loading ? null : () => guard(context, app.refresh), icon: app.loading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.refresh)),
            ],
          ),
          body: IndexedStack(index: tab, children: [ShopTab(onGoCart: () => goTab(1)), CartTab(onOrdered: () => goTab(2)), OrdersTab(onReorder: () => goTab(1)), AccountTab(), const ServicesTab()]),
          bottomNavigationBar: NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: goTab,
            destinations: [
              NavigationDestination(icon: Icon(Icons.storefront), label: tr('المنتجات')),
              NavigationDestination(icon: Badge(isLabelVisible: app.cartCount > 0, label: Text('${app.cartCount}'), child: const Icon(Icons.shopping_cart)), label: tr('السلة')),
              NavigationDestination(icon: Icon(Icons.receipt_long), label: tr('طلباتي')),
              NavigationDestination(icon: Icon(Icons.account_balance_wallet), label: tr('حسابي')),
              NavigationDestination(icon: Badge(isLabelVisible: app.supportUnread > 0, label: Text('${app.supportUnread}'), child: const Icon(Icons.support_agent)), label: tr('خدمات')),
            ],
          ),
        ),
      );
}

class ShopTab extends StatefulWidget {
  final VoidCallback onGoCart;
  const ShopTab({super.key, required this.onGoCart});
  @override
  State<ShopTab> createState() => _ShopTabState();
}

class _ShopTabState extends State<ShopTab> {
  String q = '';

  @override
  Widget build(BuildContext context) {
    final banner = app.settings['app.customer.home_banner'];
    final bText = banner is Map ? '${banner['text'] ?? ''}' : '';
    final bImg = banner is Map ? '${banner['image'] ?? ''}' : '';
    final list = app.products.where((p) => q.isEmpty || '${p['name']}'.contains(q)).toList();
    return RefreshIndicator(
      onRefresh: app.refresh,
      child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
        if (bText.isNotEmpty || bImg.isNotEmpty)
          Card(
            margin: const EdgeInsets.all(12),
            clipBehavior: Clip.antiAlias,
            child: Stack(alignment: Alignment.bottomRight, children: [
              if (bImg.isNotEmpty) imageFrom(bImg, height: 150) else Container(height: 90, color: Theme.of(context).colorScheme.primaryContainer),
              if (bText.isNotEmpty) Container(width: double.infinity, color: Colors.black54, padding: const EdgeInsets.all(10), child: Text(bText, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700))),
            ]),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
          child: TextField(decoration: InputDecoration(prefixIcon: Icon(Icons.search), hintText: tr('ابحث عن منتج'), border: OutlineInputBorder()), onChanged: (v) => setState(() => q = v.trim())),
        ),
        if (list.isEmpty) const Padding(padding: EdgeInsets.all(32), child: Center(child: Text('مفيش منتجات'))),
        for (final p in list) _ProductCard(p),
        if (app.cartCount > 0)
          Padding(padding: const EdgeInsets.all(12), child: FilledButton.icon(onPressed: widget.onGoCart, icon: const Icon(Icons.shopping_cart_checkout), label: Text('السلة (${app.cartCount}) · ${money(app.cartTotal)}'))),
      ]),
    );
  }
}

class _ProductCard extends StatelessWidget {
  final J p;
  const _ProductCard(this.p);
  @override
  Widget build(BuildContext context) {
    final id = p['id'] as int, pack = n(p['pack_size']), inCart = app.cart[id] ?? 0;
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      clipBehavior: Clip.antiAlias,
      child: Row(children: [
        SizedBox(width: 96, height: 110, child: imageFrom('${p['image_url'] ?? ''}', height: 110)),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${p['name']}', style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(money(n(p['price'])), style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w800)),
              if (pack > 1) Text('${p['pack_name']} = ${qty(pack)} ${p['unit']}', style: const TextStyle(fontSize: 12)),
              Row(children: [
                QtyStepper(value: inCart, onChanged: (v) => app.setQty(id, v)),
                if (pack > 1) TextButton(onPressed: () => app.setQty(id, inCart + pack), child: Text('+${p['pack_name']}')),
              ]),
            ]),
          ),
        ),
      ]),
    );
  }
}
