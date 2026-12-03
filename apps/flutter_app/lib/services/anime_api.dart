import 'package:dio/dio.dart';

import '../models/anime.dart';
import 'api_config.dart';

class AnimeApiException implements Exception {
  const AnimeApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// Public NexaDev catalog client. Anime browsing does not depend on AnimeKu's
/// member backend, so it works on Android and Web without a relative API URL.
class AnimeApi {
  AnimeApi({Dio? dio, String? baseUrl})
      : _dio = dio ?? Dio(BaseOptions(
          connectTimeout: const Duration(seconds: 20),
          receiveTimeout: const Duration(seconds: 30),
          sendTimeout: const Duration(seconds: 20),
          headers: const {'Accept': 'application/json'},
        )),
        _baseUrl = baseUrl ?? ApiConfig.animeApiBaseUrl;

  final Dio _dio;
  final String _baseUrl;

  Future<List<Anime>> browse(String category, {int page = 1}) async {
    const supported = {'ongoing', 'completed', 'popular'};
    if (!supported.contains(category)) {
      throw ArgumentError.value(category, 'category', 'Use ongoing, completed, or popular.');
    }
    if (page < 1) throw ArgumentError.value(page, 'page', 'Page must be at least 1.');
    final payload = await _get({category: 1, 'page': page});
    return animeList(payload);
  }

  Future<AnimeSearchResponse> searchResponse(String query) async {
    if (query.trim().isEmpty) return const AnimeSearchResponse(query: '', total: 0, results: []);
    return AnimeSearchResponse.fromJson(await _get({'search': query.trim()}));
  }

  Future<List<Anime>> search(String query) async => (await searchResponse(query)).results;

  Future<Map<String, dynamic>> details(String url) async {
    _requireSourceUrl(url, 'anime');
    return _mapPayload(await _get({'details': url}), 'details');
  }

  Future<AnimeDetails> detailsModel(String url) async =>
      AnimeDetails.fromJson(await details(url));

  Future<Map<String, dynamic>> stream(String episodeUrl) async {
    _requireSourceUrl(episodeUrl, 'episode');
    return _mapPayload(await _get({'stream': episodeUrl}), 'stream');
  }

  Future<AnimeStream> streamModel(String episodeUrl) async =>
      AnimeStream.fromJson(await stream(episodeUrl));

  Future<Map<String, dynamic>> schedule() async =>
      _mapPayload(await _get({'schedule': 1}), 'schedule');

  Future<AnimeSchedule> scheduleModel() async =>
      AnimeSchedule.fromJson(await schedule());

  Uri buildRequestUri(Map<String, Object?> query) =>
      ApiConfig.animeUri(query, baseUrl: _baseUrl);

  Future<dynamic> _get(Map<String, Object?> query) async {
    try {
      final response = await _dio.getUri(buildRequestUri(query));
      final data = response.data;
      if (data is! Map) {
        throw const AnimeApiException('Anime catalog returned an unreadable response.');
      }
      if (data['success'] == false) {
        throw AnimeApiException(_apiMessage(data));
      }
      if (data['data'] == null) {
        throw const AnimeApiException('Anime catalog returned no data. Please try again later.');
      }
      return Map<String, dynamic>.from(data);
    } on AnimeApiException {
      rethrow;
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      final message = switch (error.type) {
        DioExceptionType.connectionTimeout || DioExceptionType.sendTimeout || DioExceptionType.receiveTimeout =>
          'The anime catalog timed out. Check your connection and try again.',
        DioExceptionType.connectionError =>
          'Could not connect to the anime catalog. Check your internet connection and try again.',
        _ => status == null
            ? 'Anime catalog request failed. Please try again.'
            : 'Anime catalog returned HTTP $status. Please try again.',
      };
      throw AnimeApiException(message, statusCode: status);
    } on FormatException catch (error) {
      throw AnimeApiException('Anime catalog configuration is invalid: ${error.message}');
    }
  }

  Map<String, dynamic> _mapPayload(dynamic payload, String name) {
    if (payload is! Map<String, dynamic>) {
      throw AnimeApiException('Anime catalog returned invalid $name data.');
    }
    return payload;
  }

  static String _apiMessage(Map<dynamic, dynamic> payload) {
    final value = payload['message'] ?? payload['error'] ?? payload['detail'];
    return value is String && value.trim().isNotEmpty
        ? value.trim()
        : 'Anime catalog could not complete this request.';
  }

  static void _requireSourceUrl(String value, String label) {
    final uri = Uri.tryParse(value.trim());
    if (uri == null || !uri.isAbsolute || (uri.scheme != 'https' && uri.scheme != 'http')) {
      throw ArgumentError.value(value, label, 'Expected the original absolute catalog URL.');
    }
  }
}
