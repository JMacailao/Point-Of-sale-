// Firebase Authentication through its REST API (no native Firebase setup or
// google-services.json needed). Produces the same Firebase ID tokens as the
// website's Firebase SDK, which Supabase verifies (Third-Party Auth).
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'config.dart';

class AuthException implements Exception {
  AuthException(this.code, this.message);
  final String code;
  final String message;
  @override
  String toString() => message;
}

class FirebaseUser {
  FirebaseUser({required this.uid, required this.email, required this.idToken, required this.refreshToken, required this.expiresAt});
  final String uid;
  final String email;
  String idToken;
  String refreshToken;
  DateTime expiresAt;

  Map<String, dynamic> toJson() => {'uid': uid, 'email': email, 'refreshToken': refreshToken};
}

class FirebaseAuthRest {
  static const _prefsKey = 'pos.firebaseUser';
  static const _idt = 'https://identitytoolkit.googleapis.com/v1/accounts';
  FirebaseUser? currentUser;

  Future<void> restore() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null) return;
    final j = jsonDecode(raw) as Map<String, dynamic>;
    currentUser = FirebaseUser(uid: j['uid'], email: j['email'], idToken: '', refreshToken: j['refreshToken'],
        expiresAt: DateTime.fromMillisecondsSinceEpoch(0));
    try {
      await idToken(forceRefresh: true);
    } on AuthException catch (e) {
      if (e.code != 'NETWORK') await signOut();
    }
  }

  Future<FirebaseUser> signIn(String email, String password) =>
      _account('signInWithPassword', {'email': email, 'password': password, 'returnSecureToken': true});

  Future<FirebaseUser> signUp(String email, String password) =>
      _account('signUp', {'email': email, 'password': password, 'returnSecureToken': true});

  Future<void> sendPasswordReset(String email) async {
    try {
      await _post('$_idt:sendOobCode', {'requestType': 'PASSWORD_RESET', 'email': email});
    } on AuthException catch (e) {
      if (e.code != 'EMAIL_NOT_FOUND') rethrow; // do not reveal whether an account exists
    }
  }

  /// Deletes the signed-in Firebase account (used when store registration fails).
  Future<void> deleteCurrentUser() async {
    final token = await idToken();
    if (token != null) await _post('$_idt:delete', {'idToken': token});
    await signOut();
  }

  Future<void> signOut() async {
    currentUser = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefsKey);
  }

  /// A valid ID token, refreshed when it expires within 5 minutes.
  Future<String?> idToken({bool forceRefresh = false}) async {
    final u = currentUser;
    if (u == null) return null;
    if (!forceRefresh && u.idToken.isNotEmpty && u.expiresAt.isAfter(DateTime.now().add(const Duration(minutes: 5)))) {
      return u.idToken;
    }
    http.Response res;
    try {
      res = await http.post(Uri.parse('https://securetoken.googleapis.com/v1/token?key=$firebaseApiKey'),
          headers: {'Content-Type': 'application/x-www-form-urlencoded'},
          body: {'grant_type': 'refresh_token', 'refresh_token': u.refreshToken});
    } catch (_) {
      throw AuthException('NETWORK', 'Cannot reach the server. Check your internet connection.');
    }
    final j = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode != 200) throw _error(j);
    u.idToken = j['id_token'];
    u.refreshToken = j['refresh_token'];
    u.expiresAt = DateTime.now().add(Duration(seconds: int.parse('${j['expires_in']}')));
    await _save(u);
    return u.idToken;
  }

  Future<FirebaseUser> _account(String action, Map<String, dynamic> body) async {
    final j = await _post('$_idt:$action', body);
    final u = FirebaseUser(
      uid: j['localId'], email: j['email'] ?? body['email'], idToken: j['idToken'], refreshToken: j['refreshToken'],
      expiresAt: DateTime.now().add(Duration(seconds: int.parse('${j['expiresIn']}'))));
    currentUser = u;
    await _save(u);
    return u;
  }

  Future<Map<String, dynamic>> _post(String url, Map<String, dynamic> body) async {
    http.Response res;
    try {
      res = await http.post(Uri.parse('$url?key=$firebaseApiKey'),
          headers: {'Content-Type': 'application/json'}, body: jsonEncode(body));
    } catch (_) {
      throw AuthException('NETWORK', 'Cannot reach the server. Check your internet connection.');
    }
    final j = res.body.isEmpty ? <String, dynamic>{} : jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode != 200) throw _error(j);
    return j;
  }

  Future<void> _save(FirebaseUser u) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, jsonEncode(u.toJson()));
  }

  AuthException _error(Map<String, dynamic> j) {
    final raw = '${j['error'] is Map ? j['error']['message'] : j['error'] ?? 'ERROR'}';
    final code = raw.split(' ').first.split(':').first.trim();
    const messages = {
      'INVALID_LOGIN_CREDENTIALS': 'Incorrect email or password.',
      'INVALID_PASSWORD': 'Incorrect email or password.',
      'EMAIL_NOT_FOUND': 'Incorrect email or password.',
      'USER_DISABLED': 'This account has been disabled.',
      'TOO_MANY_ATTEMPTS_TRY_LATER': 'Too many attempts. Please wait a moment and try again.',
      'EMAIL_EXISTS': 'An account with this email address already exists. Sign in instead — if you never finished creating your store, signing in lets you continue.',
      'INVALID_EMAIL': 'Enter a valid email address.',
      'WEAK_PASSWORD': 'The password is too weak.',
      'OPERATION_NOT_ALLOWED': 'Email/password sign-in is disabled in Firebase.',
      'ADMIN_ONLY_OPERATION': 'Account creation is disabled in Firebase (Authentication > Settings > User actions).',
      'TOKEN_EXPIRED': 'Your session has ended. Please sign in again.',
      'INVALID_REFRESH_TOKEN': 'Your session has ended. Please sign in again.',
      'USER_NOT_FOUND': 'Your session has ended. Please sign in again.',
    };
    if (raw.contains('API_KEY_HTTP_REFERRER_BLOCKED') || raw.contains('requests-from-referer')) {
      return AuthException('KEY_RESTRICTED', 'The Firebase API key only allows the website. In Google Cloud > Credentials, allow Android apps for this key.');
    }
    return AuthException(code, messages[code] ?? raw);
  }
}

final firebaseAuth = FirebaseAuthRest();
