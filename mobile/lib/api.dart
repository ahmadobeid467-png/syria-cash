import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class Api {
  static const base = String.fromEnvironment('API', defaultValue: 'http://10.0.2.2:8000');
  static const _store = FlutterSecureStorage();
  static final http.Client _client = http.Client();

  static Future<String?> get access => _store.read(key: 'access');
  static Future<String?> get refreshToken => _store.read(key: 'refresh');

  static Future<Map<String, String>> _headers({bool auth = true}) async {
    final h = {'Content-Type': 'application/json'};
    if (auth) {
      final t = await access;
      if (t != null) h['Authorization'] = 'Bearer $t';
    }
    return h;
  }

  static Future<Map<String, dynamic>> post(String path, Map body, {bool auth = true}) {
    return _withRetry(() async => _client.post(
      Uri.parse('$base$path'),
      headers: await _headers(auth: auth),
      body: jsonEncode(body),
    ));
  }

  static Future<Map<String, dynamic>> get(String path) {
    return _withRetry(() async => _client.get(
      Uri.parse('$base$path'),
      headers: await _headers(),
    ));
  }

  static Future<Map<String, dynamic>> getCached(String path) async {
    try {
      final r = await get(path);
      await _store.write(key: 'cache:$path', value: jsonEncode(r));
      return r;
    } catch (_) {
      final c = await _store.read(key: 'cache:$path');
      if (c != null) {
        try { return jsonDecode(c) as Map<String, dynamic>; } catch (_) {}
      }
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> _withRetry(
    Future<http.Response> Function() send,
  ) async {
    Future<http.Response?> attempt(Duration t) async {
      try { return await send().timeout(t); } catch (_) { return null; }
    }

    var r = await attempt(const Duration(seconds: 15));

    if (r == null) {
      await Future.delayed(const Duration(seconds: 1));
      r = await attempt(const Duration(seconds: 60));
    }

    if (r == null) {
      await Future.delayed(const Duration(seconds: 3));
      r = await attempt(const Duration(seconds: 30));
    }

    if (r == null) throw Exception('لا يوجد اتصال — تحقق من الشبكة');

    if (r.statusCode == 401) {
      final ok = await _refreshTokens();
      if (ok) {
        final again = await attempt(const Duration(seconds: 30));
        if (again != null) r = again;
      }
    }

    return _handle(r);
  }

  static Future<bool> _refreshTokens() async {
    final rt = await refreshToken;
    if (rt == null) return false;
    try {
      final r = await _client.post(
        Uri.parse('$base/api/auth/refresh'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'refresh': rt}),
      ).timeout(const Duration(seconds: 20));
      if (r.statusCode >= 400) { await clear(); return false; }
      final data = jsonDecode(r.body) as Map<String, dynamic>;
      final na = data['access']?.toString();
      final nr = data['refresh']?.toString() ?? rt;
      if (na == null) return false;
      await saveTokens(na, nr);
      return true;
    } catch (_) { return false; }
  }

  static Map<String, dynamic> _handle(http.Response r) {
    final data = r.body.isEmpty ? <String, dynamic>{} : jsonDecode(r.body) as Map<String, dynamic>;
    if (r.statusCode >= 400) {
      throw Exception(data['detail']?.toString() ?? 'request failed (${r.statusCode})');
    }
    return data;
  }

  static Future<void> saveTokens(String access, String refresh) async {
    await _store.write(key: 'access', value: access);
    await _store.write(key: 'refresh', value: refresh);
  }

  static Future<void> clear() => _store.deleteAll();
}
