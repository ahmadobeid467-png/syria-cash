import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class Api {
  static const base = String.fromEnvironment('API', defaultValue: 'http://10.0.2.2:8000');
  static const _store = FlutterSecureStorage();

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

  static Future<Map<String, dynamic>> post(String path, Map body, {bool auth = true}) async {
    final r = await http.post(Uri.parse('$base$path'),
        headers: await _headers(auth: auth), body: jsonEncode(body));
    return _handle(r);
  }

  static Future<Map<String, dynamic>> get(String path) async {
    final r = await http.get(Uri.parse('$base$path'), headers: await _headers());
    return _handle(r);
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
