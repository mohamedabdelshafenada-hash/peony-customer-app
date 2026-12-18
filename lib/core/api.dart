import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class NetworkError implements Exception {}

class ApiError implements Exception {
  final String message;
  final int status;
  ApiError(this.message, this.status);
  @override
  String toString() => message;
}

class Api {
  final String base;
  final String? token;
  Api(this.base, this.token);

  Map<String, String> get _h => {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
        if (token != null) 'X-Token': token!, // بعض الاستضافات بتشيل Authorization
      };

  /// السيرفر PHP: المسار بيتبعت كـ ?r=/path وباقي الباراميترات بتتضاف عليه
  Uri _u(String path) {
    final i = path.indexOf('?');
    final p0 = i < 0 ? path : path.substring(0, i);
    final qs = i < 0 ? '' : '&${path.substring(i + 1)}';
    return Uri.parse('$base/api/index.php?r=${Uri.encodeQueryComponent(p0)}$qs');
  }

  Future<dynamic> get(String path) => _go(() => http.get(_u(path), headers: _h));
  Future<dynamic> post(String path, Object body, {int timeoutSec = 25}) => _go(() => http.post(_u(path), headers: _h, body: jsonEncode(body)), timeoutSec);

  Future<dynamic> _go(Future<http.Response> Function() f, [int timeoutSec = 25]) async {
    final http.Response r;
    try {
      r = await f().timeout(Duration(seconds: timeoutSec));
    } catch (_) {
      throw NetworkError(); // مفيش نت أو السيرفر مش متاح
    }
    dynamic body;
    try {
      body = r.body.isEmpty ? <String, dynamic>{} : jsonDecode(utf8.decode(r.bodyBytes));
    } catch (_) {
      throw ApiError('رد غير صالح من السيرفر. راجع عنوان السيرفر.', r.statusCode);
    }
    if (r.statusCode >= 400) {
      throw ApiError(body is Map ? '${body['error'] ?? 'حصل خطأ'}' : 'حصل خطأ', r.statusCode);
    }
    return body;
  }
}

/// تخزين محلي بسيط (JSON). مناسب لآلاف العملاء. لو الأرقام كبرت جدًا ننقل لـ sqflite.
class Store {
  late SharedPreferences _p;
  Future<void> init() async => _p = await SharedPreferences.getInstance();

  String? str(String k) => _p.getString(k);
  Future<void> setStr(String k, String? v) async => v == null ? _p.remove(k) : _p.setString(k, v);
  dynamic json(String k) {
    final s = _p.getString(k);
    return s == null ? null : jsonDecode(s);
  }

  Future<void> setJson(String k, dynamic v) => _p.setString(k, jsonEncode(v));
  Future<void> remove(String k) => _p.remove(k);
}
