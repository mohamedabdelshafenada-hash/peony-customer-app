import 'dart:async';
import 'package:flutter/foundation.dart';
import 'api.dart';
import 'util.dart';

final app = AppState();

class AppState extends ChangeNotifier {
  final store = Store();
  Api? api;
  String baseUrl = '';
  bool ready = false, online = true, loading = false;
  J boot = {};
  Map<int, double> cart = {};
  Timer? _timer;

  bool get loggedIn => api?.token != null;
  /// تعديل النصوص من لوحة التحكم (ui.text.customer): النص الأصلي -> النص البديل
  String t(String s) {
    final m = settings['ui.text.customer'];
    if (m is Map) {
      final v = m[s];
      if (v is String && v.isNotEmpty) return v;
    }
    return s;
  }

  J pub = {}; // إعدادات الهوية العامة (قبل تسجيل الدخول)
  J get settings => {...pub, ...((boot['settings'] ?? <String, dynamic>{}) as J)};
  String get brandName => '${settings['brand.name'] ?? 'Peony'}';
  J get customer => (boot['customer'] ?? <String, dynamic>{}) as J;
  double get balance => n(boot['balance']);
  List<J> _list(String k) => ((boot[k] ?? []) as List).map((e) => J.from(e as Map)).toList();
  List<J> get products => _list('products');
  List<J> get orders => _list('orders');
  List<J> get invoices => _list('invoices');
  List<J> get payments => _list('payments');
  J? product(int id) {
    for (final p in products) {
      if (p['id'] == id) return p;
    }
    return null;
  }

  Future<void> init() async {
    await store.init();
    baseUrl = store.str('base') ?? '';
    pub = (store.json('pub') ?? <String, dynamic>{}) as J;
    final token = store.str('token');
    if (token != null && baseUrl.isNotEmpty) api = Api(baseUrl, token);
    boot = (store.json('boot') ?? <String, dynamic>{}) as J;
    final c = store.json('cart');
    if (c is Map) cart = {for (final e in c.entries) int.parse('${e.key}'): n(e.value)};
    ready = true;
    notifyListeners();
    loadPublic();
    if (loggedIn) {
      refresh();
      _timer = Timer.periodic(const Duration(seconds: 60), (_) => refresh());
    }
  }

  Future<void> loadPublic() async {
    if (baseUrl.isEmpty) return;
    try {
      pub = (await Api(baseUrl, null).get('/settings/public?scope=customer_app')) as J;
      await store.setJson('pub', pub);
      notifyListeners();
    } catch (_) {}
  }

  Future<void> login(String url, String phone, String password) async {
    final base = url.trim().replaceAll(RegExp(r'/+$'), '');
    final r = await Api(base, null).post('/auth/login', {'phone': phone.trim(), 'password': password});
    if (r['user']['kind'] != 'customer') throw AppError('الحساب ده مش حساب عميل');
    baseUrl = base;
    api = Api(base, r['token'] as String);
    await store.setStr('base', base);
    await store.setStr('token', r['token'] as String);
    await refresh(throwErrors: true);
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 60), (_) => refresh());
  }

  Future<void> logout() async {
    _timer?.cancel();
    api = null;
    boot = {};
    cart = {};
    for (final k in ['token', 'boot', 'cart']) {
      await store.remove(k);
    }
    notifyListeners();
  }

  Future<void> refresh({bool throwErrors = false}) async {
    if (api == null) return;
    loading = true;
    notifyListeners();
    try {
      boot = (await api!.get('/app/bootstrap')) as J;
      await store.setJson('boot', boot);
      online = true;
      // شيل من السلة أي صنف اتوقف
      cart.removeWhere((id, _) => product(id) == null);
    } on NetworkError {
      online = false;
      if (throwErrors) throw AppError('مش قادر أوصل للسيرفر. راجع العنوان والإنترنت.');
    } on ApiError catch (e) {
      if (e.status == 401) {
        await logout();
        return;
      }
      if (throwErrors) rethrow;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  // ---------- السلة ----------
  int get cartCount => cart.values.where((v) => v > 0).length;
  double get cartTotal {
    var s = 0.0;
    cart.forEach((id, q) => s += n(product(id)?['price']) * q);
    return s;
  }

  Future<void> setQty(int id, double q) async {
    if (q <= 0) {
      cart.remove(id);
    } else {
      cart[id] = q;
    }
    await store.setJson('cart', {for (final e in cart.entries) '${e.key}': e.value});
    notifyListeners();
  }

  /// بيبعت الطلب. بيروح تلقائيًا لمندوب منطقتك.
  Future<J> placeOrder(String notes) async {
    if (cart.isEmpty) throw AppError('السلة فاضية');
    if (!online) throw AppError('محتاج اتصال بالإنترنت عشان تبعت الطلب.');
    final r = await api!.post('/app/orders', {
      'items': [for (final e in cart.entries) {'productId': e.key, 'qty': e.value}],
      'notes': notes,
    }) as J;
    cart = {};
    await store.setJson('cart', {});
    await refresh();
    return r;
  }

  Future<J> invoice(int id) async => (await api!.get('/app/invoices/$id')) as J;

  // ---------- الدعم الفني والتشخيص ----------
  int get supportUnread => (boot['support_unread'] as num?)?.toInt() ?? 0;
  Future<J> supportFetch({int after = 0}) async => (await api!.get('/app/support?after=$after')) as J;
  Future<void> supportSend(String body) async {
    await api!.post('/app/support', {'body': body});
  }

  Future<J> diagnose(String dataUrl, String crop, String notes) async {
    if (!online) throw AppError('التشخيص محتاج اتصال بالإنترنت.');
    return (await api!.post('/app/diagnose', {'image': dataUrl, 'crop': crop, 'notes': notes}, timeoutSec: 90)) as J;
  }

  Future<List<J>> diagnoses() async => ((await api!.get('/app/diagnoses')) as List).map((e) => J.from(e as Map)).toList();

  Future<void> cancelOrder(int id) async {
    await api!.post('/app/orders/$id/cancel', {});
    await refresh();
  }

  /// إعادة طلب قديم: بيضيف أصنافه للسلة
  Future<int> reorder(J order) async {
    var added = 0;
    for (final i in (order['items'] as List)) {
      final id = i['product_id'] as int;
      if (product(id) != null) {
        cart[id] = (cart[id] ?? 0) + n(i['qty']);
        added++;
      }
    }
    await store.setJson('cart', {for (final e in cart.entries) '${e.key}': e.value});
    notifyListeners();
    return added;
  }
}
