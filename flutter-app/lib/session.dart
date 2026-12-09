// The signed-in user's context (verified by Supabase from the Firebase token):
// user, store, role and effective permissions — the same as the website's
// get_my_context.
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'auth.dart';

enum Phase { loading, signedOut, needsStore, setupIncomplete, ready, error }

class AppState extends ChangeNotifier {
  Phase phase = Phase.loading;
  Map<String, dynamic>? status; // get_setup_status
  Map<String, dynamic>? ctx; // get_my_context
  String? message; // shown on the login screen
  String? fatal;

  Map<String, dynamic> get store => Map<String, dynamic>.from(ctx?['store'] ?? {});
  String get storeId => '${store['id']}';
  Map<String, dynamic> get user => Map<String, dynamic>.from(ctx?['user'] ?? {});
  List<String> get permissions => List<String>.from(ctx?['permissions'] ?? const []);
  bool can(List<String> perms) => perms.any(permissions.contains);
  String get currency => '${store['currency'] ?? 'PHP'}';

  Future<void> boot() async {
    phase = Phase.loading;
    fatal = null;
    notifyListeners();
    onSessionError = (err) async {
      if (ctx == null) return;
      message = err.message;
      await signOut();
    };
    try {
      status = Map<String, dynamic>.from(await rpc('get_setup_status'));
    } catch (e) {
      fatal = 'Cannot reach the database. $e';
      phase = Phase.error;
      notifyListeners();
      return;
    }
    await firebaseAuth.restore();
    await _afterAuth();
  }

  Future<void> _afterAuth() async {
    if (firebaseAuth.currentUser == null) {
      ctx = null;
      phase = Phase.signedOut;
      notifyListeners();
      return;
    }
    try {
      await loadContext();
      phase = Phase.ready;
    } on ApiError catch (e) {
      ctx = null;
      if (e.code == 'PROFILE_NOT_FOUND' && status?['setupCompleted'] == true) {
        phase = Phase.needsStore;
      } else if (e.code == 'NETWORK') {
        fatal = e.message;
        phase = Phase.error;
      } else {
        message = e.code == 'SESSION'
            ? 'Supabase did not accept the Firebase sign-in. Enable Firebase under Supabase > Authentication > Third-Party Auth.'
            : e.message;
        await firebaseAuth.signOut();
        phase = Phase.signedOut;
      }
    }
    if (status?['adminClaimed'] != true || ctx?['setup']?['pendingStoreSetup'] == true) {
      phase = Phase.setupIncomplete;
    }
    notifyListeners();
  }

  Future<void> loadContext() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('pos.storeId');
    try {
      ctx = Map<String, dynamic>.from(await rpc('get_my_context', {'p_store_id': saved}));
    } on ApiError catch (e) {
      if (saved != null && e.code == 'STORE_ACCESS_DENIED') {
        ctx = Map<String, dynamic>.from(await rpc('get_my_context', {}));
      } else {
        rethrow;
      }
    }
    if (ctx?['store']?['id'] != null) await prefs.setString('pos.storeId', '${ctx!['store']['id']}');
  }

  Future<void> signIn(String email, String password) async {
    message = null;
    await firebaseAuth.signIn(email, password);
    await _afterAuth();
    if (phase == Phase.ready) rpc('record_auth_event', {'p_action': 'login', 'p_store_id': storeId}).catchError((_) => null);
  }

  /// New account + new store (or only the store when [finishing]).
  Future<void> register({required bool finishing, String? email, String? password, required String fullName,
      required Map<String, dynamic> storeData}) async {
    var created = false;
    if (!finishing) {
      await firebaseAuth.signUp(email!, password!);
      created = true;
    }
    String storeId;
    try {
      storeId = '${await rpc('register_store', {'p_full_name': fullName, 'p_store': storeData})}';
    } catch (_) {
      if (created) await firebaseAuth.deleteCurrentUser().catchError((_) => firebaseAuth.signOut());
      rethrow;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('pos.storeId', storeId);
    status = Map<String, dynamic>.from(await rpc('get_setup_status'));
    await _afterAuth();
    rpc('record_auth_event', {'p_action': 'login', 'p_store_id': storeId}).catchError((_) => null);
  }

  Future<void> signOut() async {
    if (ctx != null) await rpc('record_auth_event', {'p_action': 'logout', 'p_store_id': storeId}).catchError((_) => null);
    ctx = null;
    await firebaseAuth.signOut();
    phase = Phase.signedOut;
    notifyListeners();
  }
}

final app = AppState();
