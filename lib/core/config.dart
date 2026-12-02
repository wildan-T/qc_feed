import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:shared_preferences/shared_preferences.dart';

/// Alamat server API.
/// - Web yang disajikan oleh server API itu sendiri: otomatis memakai alamat halaman (tidak perlu diatur).
/// - APK: diisi sekali lewat ikon pengaturan di layar login, lalu diingat.
class ServerConfig {
  static const _key = 'server_url';
  static String? _saved;

  static String get baseUrl => _saved ?? (kIsWeb ? Uri.base.origin : '');
  static bool get isConfigured => baseUrl.isNotEmpty;

  static Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    _saved = p.getString(_key);
  }

  static Future<void> save(String input) async {
    var u = input.trim();
    while (u.endsWith('/')) {
      u = u.substring(0, u.length - 1);
    }
    if (u.isNotEmpty && !u.startsWith('http')) u = 'http://$u';
    final p = await SharedPreferences.getInstance();
    if (u.isEmpty) {
      await p.remove(_key);
      _saved = null;
    } else {
      await p.setString(_key, u);
      _saved = u;
    }
  }
}
