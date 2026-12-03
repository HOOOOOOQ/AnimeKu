import 'package:dio/dio.dart';
import 'auth_service.dart';

final String _memberApiBase = const String.fromEnvironment('API_BASE_URL', defaultValue: '/api').endsWith('/') ? const String.fromEnvironment('API_BASE_URL', defaultValue: '/api') : '${const String.fromEnvironment('API_BASE_URL', defaultValue: '/api')}/';

class MemberApi {
  MemberApi(this._auth) : _dio = Dio(BaseOptions(baseUrl: _memberApiBase));
  final AuthService _auth; final Dio _dio;
  Future<Response<dynamic>> _authenticated(Future<Response<dynamic>> Function(Options options) request) async {
    var token = await _auth.accessToken(); if (token == null) throw StateError('Sign in to access your account.');
    try { return await request(Options(headers: {'Authorization': 'Bearer $token'})); }
    on DioException catch (error) { if (error.response?.statusCode != 401) rethrow; token = await _auth.refreshAccessToken(); if (token == null) rethrow; return request(Options(headers: {'Authorization': 'Bearer $token'})); }
  }
  Future<List<Map<String, dynamic>>> favorites() async { final response = await _authenticated((options) => _dio.get('member/favorites', options: options)); return ((response.data as Map)['items'] as List).whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList(); }
  Future<void> addFavorite({required String url, required String title, String? image}) async { await _authenticated((options) => _dio.put('member/favorites', data: {'animeUrl': url, 'title': title, if (image != null && image.isNotEmpty) 'image': image}, options: options)); }
  Future<void> removeFavorite(String url) async { await _authenticated((options) => _dio.delete('member/favorites', queryParameters: {'animeUrl': url}, options: options)); }
  Future<List<Map<String, dynamic>>> history() async { final response = await _authenticated((options) => _dio.get('member/history', options: options)); return ((response.data as Map)['items'] as List).whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList(); }
}
