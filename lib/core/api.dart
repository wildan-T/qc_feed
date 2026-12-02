import 'package:dio/dio.dart';
import 'config.dart';
import 'token_store.dart';

class ApiClient {
  ApiClient(this._onUnauthorized) {
    dio = Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 20),
    ));
    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (o, h) async {
        o.baseUrl = ServerConfig.baseUrl;
        final t = await TokenStore.read();
        if (t != null) o.headers['Authorization'] = 'Bearer $t';
        h.next(o);
      },
      onError: (e, h) {
        final isLogin = e.requestOptions.path.endsWith('/auth/login');
        if (e.response?.statusCode == 401 && !isLogin) _onUnauthorized();
        h.next(e);
      },
    ));
  }

  final void Function() _onUnauthorized;
  late final Dio dio;
}

/// Pesan error yang ramah untuk ditampilkan ke pengguna.
String errorMessage(Object e) {
  if (e is DioException) {
    final d = e.response?.data;
    if (d is Map && d['message'] is String) return d['message'] as String;
    if (d is Map && d['errors'] is Map) {
      final m = d['errors'] as Map;
      if (m.isNotEmpty && m.values.first is List && (m.values.first as List).isNotEmpty) {
        return (m.values.first as List).first.toString();
      }
    }
    switch (e.type) {
      case DioExceptionType.connectionError:
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        return 'Tidak bisa terhubung ke server. Periksa alamat server dan koneksi Wi-Fi.';
      default:
        break;
    }
    return 'Terjadi kesalahan (kode ${e.response?.statusCode ?? 'tanpa respons'}).';
  }
  return 'Terjadi kesalahan: $e';
}
