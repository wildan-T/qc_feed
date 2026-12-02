import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/api.dart';
import '../../core/config.dart';
import '../../core/token_store.dart';

class AuthState {
  const AuthState({this.ready = false, this.token, this.name, this.roles});
  final bool ready;
  final String? token;
  final String? name;
  final String? roles;
}

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() {
    Future.microtask(_restore);
    return const AuthState();
  }

  Future<void> _restore() async {
    await ServerConfig.load();
    final token = await TokenStore.read();
    final prefs = await SharedPreferences.getInstance();
    state = AuthState(ready: true, token: token, name: prefs.getString('user_name'));
  }

  Future<void> login(String email, String password) async {
    final res = await ref.read(apiProvider).dio.post('/auth/login', data: {
      'email': email,
      'password': password,
    });
    final d = res.data as Map<String, dynamic>;
    final token = d['token'] as String;
    await TokenStore.write(token);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_name', d['picName'] as String? ?? '');
    state = AuthState(ready: true, token: token, name: d['picName'] as String?, roles: d['roles'] as String?);
  }

  Future<void> logout() async {
    await TokenStore.clear();
    state = const AuthState(ready: true);
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);

final apiProvider = Provider<ApiClient>(
  (ref) => ApiClient(() => ref.read(authProvider.notifier).logout()),
);
