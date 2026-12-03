import 'package:dio/dio.dart';

import 'api_config.dart';
import 'auth_service.dart';

class CommentsApi {
  CommentsApi(this._auth)
      : _dio = Dio(BaseOptions(
          connectTimeout: const Duration(seconds: 12),
          receiveTimeout: const Duration(seconds: 20),
        ));

  final AuthService _auth;
  final Dio _dio;

  Future<List<Map<String, dynamic>>> forEpisode(String episodeUrl, {int page = 1}) async {
    final response = await _dio.getUri(
      ApiConfig.backendUri('comments', queryParameters: {'episodeUrl': episodeUrl, 'page': page}),
    );
    final data = response.data as Map;
    return ((data['items'] as List?) ?? const [])
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Future<Map<String, dynamic>> add({
    required String animeUrl,
    required String episodeUrl,
    required String content,
  }) async {
    final token = await _auth.accessToken();
    if (token == null) throw StateError('Sign in to post a comment.');
    final response = await _dio.postUri(
      ApiConfig.backendUri('comments'),
      data: {'animeUrl': animeUrl, 'episodeUrl': episodeUrl, 'content': content},
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );
    return Map<String, dynamic>.from((response.data as Map)['comment'] as Map);
  }

  Future<void> delete(String id) async {
    final token = await _auth.accessToken();
    if (token == null) throw StateError('Sign in to manage your comments.');
    await _dio.deleteUri(
      ApiConfig.backendUri('comments/$id'),
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );
  }
}
