import 'package:dio/dio.dart';
import 'auth_service.dart';
import 'api_config.dart';

class MemberApi {
  MemberApi(this._auth) : _dio = Dio(BaseOptions(connectTimeout: const Duration(seconds: 12), receiveTimeout: const Duration(seconds: 20)));
  final AuthService _auth;
  final Dio _dio;

  Future<Response<dynamic>> _authenticated(Future<Response<dynamic>> Function(Options options) request) async {
    ApiConfig.backendUri('');
    var token = await _auth.accessToken();
    if (token == null) throw StateError('Sign in to access your account.');
    try { return await request(Options(headers: {'Authorization': 'Bearer $token'})); }
    on DioException catch (error) {
      if (error.response?.statusCode != 401) rethrow;
      token = await _auth.refreshAccessToken();
      if (token == null) rethrow;
      return request(Options(headers: {'Authorization': 'Bearer $token'}));
    }
  }

  Future<Map<String, dynamic>> profile() async => _map(await _authenticated((options) => _dio.getUri(ApiConfig.backendUri('member/profile'), options: options)), 'user');
  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> values) async => _map(await _authenticated((options) => _dio.putUri(ApiConfig.backendUri('member/profile'), data: values, options: options)), 'user');
  Future<Map<String, dynamic>> publicProfile(String username) async => _map(await _authenticated((options) => _dio.getUri(ApiConfig.backendUri('member/profile/$username'), options: options)), 'user');

  Future<List<Map<String, dynamic>>> recommendations() async => _items(await _authenticated((options) => _dio.getUri(ApiConfig.backendUri('member/recommendations'), options: options)));
  Future<List<Map<String, dynamic>>> favorites() async => _items(await _authenticated((options) => _dio.getUri(ApiConfig.backendUri('member/favorites'), options: options)));
  Future<void> addFavorite({required String url, required String title, String? image}) async { await _authenticated((options) => _dio.putUri(ApiConfig.backendUri('member/favorites'), data: {'animeUrl': url, 'title': title, if (image != null && image.isNotEmpty) 'image': image}, options: options)); }
  Future<void> removeFavorite(String url) async { await _authenticated((options) => _dio.deleteUri(ApiConfig.backendUri('member/favorites'), queryParameters: {'animeUrl': url}, options: options)); }
  Future<List<Map<String, dynamic>>> history({int page = 1}) async => _items(await _authenticated((options) => _dio.getUri(ApiConfig.backendUri('member/history'), queryParameters: {'page': page}, options: options)));
  Future<Map<String, dynamic>> saveWatch({required String animeUrl, required String animeTitle, String? image, required String episodeUrl, required String episodeTitle, required double progress, required int duration}) async {
    final response = await _authenticated((options) => _dio.postUri(ApiConfig.backendUri('member/watch'), data: {'animeUrl': animeUrl, 'animeTitle': animeTitle, if (image != null && image.isNotEmpty) 'image': image, 'episodeUrl': episodeUrl, 'episodeTitle': episodeTitle, 'progress': progress.clamp(0.0, 1.0), 'duration': duration}, options: options));
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<List<Map<String, dynamic>>> members(String query) async => _items(await _authenticated((options) => _dio.getUri(ApiConfig.backendUri('community/members'), queryParameters: {'q': query}, options: options)));
  Future<List<Map<String, dynamic>>> conversations() async => _items(await _authenticated((options) => _dio.getUri(ApiConfig.backendUri('community/conversations'), options: options)));
  Future<Map<String, dynamic>> startConversation(String userId) async => _map(await _authenticated((options) => _dio.postUri(ApiConfig.backendUri('community/conversations'), data: {'memberId': userId}, options: options)), 'conversation');
  Future<List<Map<String, dynamic>>> messages({String conversationId = 'global', DateTime? before}) async => _items(await _authenticated((options) => _dio.getUri(ApiConfig.backendUri('community/messages'), queryParameters: {'conversationId': conversationId, if (before != null) 'before': before.toUtc().toIso8601String()}, options: options)));
  Future<void> markMessageRead(String messageId) async { await _authenticated((options) => _dio.patchUri(ApiConfig.backendUri('community/messages/$messageId/read'), options: options)); }
  Future<void> deleteMessage(String messageId) async { await _authenticated((options) => _dio.deleteUri(ApiConfig.backendUri('community/messages/$messageId'), options: options)); }
  Future<void> reportMessage(String messageId, String reason) async { await _authenticated((options) => _dio.postUri(ApiConfig.backendUri('community/reports'), data: {'targetId': messageId, 'reason': reason}, options: options)); }
  Future<List<Map<String, dynamic>>> blockedUsers() async => _items(await _authenticated((options) => _dio.getUri(ApiConfig.backendUri('community/blocks'), options: options)));
  Future<void> blockUser(String userId) async { await _authenticated((options) => _dio.postUri(ApiConfig.backendUri('community/blocks'), data: {'userId': userId}, options: options)); }
  Future<void> unblockUser(String userId) async { await _authenticated((options) => _dio.deleteUri(ApiConfig.backendUri('community/blocks/$userId'), options: options)); }
  Future<List<Map<String, dynamic>>> notifications() async => _items(await _authenticated((options) => _dio.getUri(ApiConfig.backendUri('community/notifications'), options: options)));
  Future<void> markNotificationRead(String id) async { await _authenticated((options) => _dio.patchUri(ApiConfig.backendUri('community/notifications/$id/read'), options: options)); }
  Future<void> markAllNotificationsRead() async { await _authenticated((options) => _dio.patchUri(ApiConfig.backendUri('community/notifications/read-all'), options: options)); }

  Future<Map<String, dynamic>> adminDashboard() async => Map<String, dynamic>.from((await _authenticated((options) => _dio.getUri(ApiConfig.backendUri('admin/dashboard'), options: options))).data as Map);
  Future<List<Map<String, dynamic>>> adminUsers({String query = '', int page = 1}) async => _items(await _authenticated((options) => _dio.getUri(ApiConfig.backendUri('admin/users'), queryParameters: {'q': query, 'page': page}, options: options)));
  Future<Map<String, dynamic>> adminUpdateUser(String userId, Map<String, dynamic> update) async => _map(await _authenticated((options) => _dio.patchUri(ApiConfig.backendUri('admin/users/$userId'), data: update, options: options)), 'user');
  Future<List<Map<String, dynamic>>> adminReports() async => _items(await _authenticated((options) => _dio.getUri(ApiConfig.backendUri('admin/reports'), options: options)));
  Future<void> adminResolveReport(String reportId, String status) async { await _authenticated((options) => _dio.patchUri(ApiConfig.backendUri('admin/reports/$reportId'), data: {'status': status}, options: options)); }
  Future<void> adminDeleteMessage(String messageId) async { await _authenticated((options) => _dio.deleteUri(ApiConfig.backendUri('admin/messages/$messageId'), options: options)); }
  Future<List<Map<String, dynamic>>> adminAuditLogs() async => _items(await _authenticated((options) => _dio.getUri(ApiConfig.backendUri('admin/audit-logs'), options: options)));

  Map<String, dynamic> _map(Response<dynamic> response, String key) => Map<String, dynamic>.from((response.data as Map)[key] as Map);
  List<Map<String, dynamic>> _items(Response<dynamic> response) => (((response.data as Map)['items'] as List?) ?? const []).whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList();
}
