// Calls Supabase database functions (POST /rest/v1/rpc/<name>) exactly like the
// website: every request carries the user's Firebase ID token, Supabase
// verifies it and row level security decides what the user may do.
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'auth.dart';
import 'config.dart';

class ApiError implements Exception {
  ApiError(this.status, this.code, this.message);
  final int status;
  final String code;
  final String message;
  @override
  String toString() => message;
}

void Function(ApiError)? onSessionError;

const _friendly = {
  '23505': 'This record already exists (duplicate name, SKU or barcode).',
  '23503': 'A referenced record does not exist.',
  '23514': 'Invalid value supplied.',
  '22P02': 'Invalid value supplied.',
  '22003': 'A number is out of range.',
  '42501': 'You do not have permission to perform this action.',
};

ApiError _parse(int status, dynamic body) {
  final b = body is Map ? body : <String, dynamic>{};
  final raw = '${b['message'] ?? b['error'] ?? 'Request failed ($status)'}';
  final m = RegExp(r'^([A-Z_]+)(?::\s*([\s\S]*))?$').firstMatch(raw);
  if (m != null && b['code'] == 'P0001') {
    final msg = (m.group(2) ?? m.group(1)!.replaceAll('_', ' ').toLowerCase());
    return ApiError(status, m.group(1)!, msg.isEmpty ? msg : msg[0].toUpperCase() + msg.substring(1));
  }
  if (b['code'] == '23505') {
    final d = '${b['details'] ?? ''} ${b['message'] ?? ''}';
    if (RegExp('sku', caseSensitive: false).hasMatch(d)) return ApiError(status, 'DUPLICATE', 'A product with this SKU already exists.');
    if (RegExp('barcode', caseSensitive: false).hasMatch(d)) return ApiError(status, 'DUPLICATE', 'A product with this barcode already exists.');
  }
  if (_friendly.containsKey(b['code'])) return ApiError(status, '${b['code']}', _friendly[b['code']]!);
  if (status == 401 || raw.toLowerCase().contains('jwt')) return ApiError(401, 'SESSION', 'Your session has ended. Please sign in again.');
  return ApiError(status, '${b['code'] ?? 'ERROR'}', raw);
}

Future<dynamic> rpc(String name, [Map<String, dynamic> args = const {}]) async {
  final headers = {'apikey': supabasePublishableKey, 'Content-Type': 'application/json', 'Accept': 'application/json'};
  try {
    final token = await firebaseAuth.idToken();
    if (token != null) headers['Authorization'] = 'Bearer $token';
  } on AuthException catch (e) {
    if (e.code == 'NETWORK') throw ApiError(0, 'NETWORK', e.message);
    final err = ApiError(401, 'SESSION', e.message);
    onSessionError?.call(err);
    throw err;
  }
  http.Response res;
  try {
    res = await http.post(Uri.parse('$supabaseUrl/rest/v1/rpc/$name'), headers: headers, body: jsonEncode(args))
        .timeout(const Duration(seconds: 30));
  } catch (_) {
    throw ApiError(0, 'NETWORK', 'Cannot reach the server. Check your internet connection.');
  }
  dynamic body;
  try {
    body = res.body.isEmpty ? null : jsonDecode(utf8.decode(res.bodyBytes));
  } catch (_) {
    body = {'message': res.body};
  }
  if (res.statusCode >= 400) {
    final err = _parse(res.statusCode, body);
    if (err.status == 401) onSessionError?.call(err);
    throw err;
  }
  return body;
}
