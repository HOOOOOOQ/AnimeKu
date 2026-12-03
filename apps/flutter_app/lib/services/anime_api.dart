import 'package:dio/dio.dart';
import '../models/anime.dart';

final String _apiBase = const String.fromEnvironment('API_BASE_URL', defaultValue: '/api').endsWith('/') ? const String.fromEnvironment('API_BASE_URL', defaultValue: '/api') : '${const String.fromEnvironment('API_BASE_URL', defaultValue: '/api')}/';

class AnimeApi {
  AnimeApi() : _dio = Dio(BaseOptions(baseUrl: _apiBase, connectTimeout: const Duration(seconds: 12), receiveTimeout: const Duration(seconds: 20), headers: {'Accept': 'application/json'}));
  final Dio _dio;
  Future<List<Anime>> browse(String category, {int page = 1}) async => animeList((await _dio.get('anime', queryParameters: {category: '1', if (category != 'schedule') 'page': page})).data);
  Future<List<Anime>> search(String query) async => animeList((await _dio.get('anime', queryParameters: {'search': query})).data);
  Future<Map<String, dynamic>> details(String url) async => Map<String, dynamic>.from((await _dio.get('anime', queryParameters: {'details': url})).data as Map);
  Future<Map<String, dynamic>> stream(String url) async => Map<String, dynamic>.from((await _dio.get('anime', queryParameters: {'stream': url})).data as Map);
  Future<Map<String, dynamic>> schedule() async => Map<String, dynamic>.from((await _dio.get('anime', queryParameters: {'schedule': '1'})).data as Map);
}
