import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';

final String _authApiBase = const String.fromEnvironment('API_BASE_URL', defaultValue: '/api').endsWith('/') ? const String.fromEnvironment('API_BASE_URL', defaultValue: '/api') : '${const String.fromEnvironment('API_BASE_URL', defaultValue: '/api')}/';

class AuthService {
  AuthService() : _dio = Dio(BaseOptions(baseUrl: _authApiBase, connectTimeout: const Duration(seconds: 12), receiveTimeout: const Duration(seconds: 20)));
  final Dio _dio;
  final _storage = const FlutterSecureStorage();
  Future<Map<String, dynamic>> signInWithGoogle() async {
    final google = GoogleSignIn(clientId: const String.fromEnvironment('GOOGLE_WEB_CLIENT_ID', defaultValue: ''), serverClientId: const String.fromEnvironment('GOOGLE_WEB_CLIENT_ID', defaultValue: ''), scopes: const ['email', 'profile']);
    final account = await google.signIn(); if (account == null) throw Exception('Sign-in was cancelled.');
    final idToken = (await account.authentication).idToken; if (idToken == null) throw Exception('Google did not issue an ID token. Verify OAuth client configuration.');
    final response = await _dio.post('auth/google', data: {'idToken': idToken});
    final data = Map<String, dynamic>.from(response.data as Map);
    await _storage.write(key: 'accessToken', value: data['accessToken'] as String?);
    await _storage.write(key: 'refreshToken', value: data['refreshToken'] as String?);
    return Map<String, dynamic>.from(data['user'] as Map);
  }
  Future<String?> accessToken() => _storage.read(key: 'accessToken');
  Future<String?> refreshAccessToken() async {
    final refresh = await _storage.read(key: 'refreshToken'); if (refresh == null) return null;
    try { final response = await _dio.post('auth/refresh', data: {'refreshToken': refresh}); final data = Map<String, dynamic>.from(response.data as Map); await _storage.write(key: 'accessToken', value: data['accessToken'] as String?); await _storage.write(key: 'refreshToken', value: data['refreshToken'] as String?); return data['accessToken'] as String?; }
    on DioException catch (error) { debugPrint('Session refresh failed: ${error.message}'); await _storage.deleteAll(); return null; }
  }
  Future<void> logout() async { final token = await _storage.read(key: 'refreshToken'); if (token != null) { try { await _dio.post('auth/logout', data: {'refreshToken': token}); } catch (error) { debugPrint('Remote logout failed; clearing local credentials: $error'); } } await _storage.deleteAll(); await GoogleSignIn().signOut(); }
}
