import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Android: secure storage. Web: shared_preferences, karena secure storage di web
/// butuh HTTPS, sedangkan jaringan pabrik memakai http://alamat-ip.
class TokenStore {
  static const _k = 'auth_token';
  static const _secure = FlutterSecureStorage();

  static Future<String?> read() async {
    if (kIsWeb) return (await SharedPreferences.getInstance()).getString(_k);
    return _secure.read(key: _k);
  }

  static Future<void> write(String token) async {
    if (kIsWeb) {
      await (await SharedPreferences.getInstance()).setString(_k, token);
    } else {
      await _secure.write(key: _k, value: token);
    }
  }

  static Future<void> clear() async {
    if (kIsWeb) {
      await (await SharedPreferences.getInstance()).remove(_k);
    } else {
      await _secure.delete(key: _k);
    }
  }
}
