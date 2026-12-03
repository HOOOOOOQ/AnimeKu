/// Compile-time endpoints shared by the Flutter services.
///
/// The public anime catalog is separate from AnimeKu's authenticated backend:
/// mobile clients must never receive a relative `/api` Dio base URL.
class ApiConfig {
  ApiConfig._();

  static const String animeApiBaseUrl = String.fromEnvironment(
    'ANIME_API_BASE_URL',
    defaultValue: 'https://api.nexadev.my.id/animasu',
  );
  static const String backendApiBaseUrl = String.fromEnvironment(
    'BACKEND_API_BASE_URL',
    defaultValue: '',
  );

  static Uri animeUri(Map<String, Object?> queryParameters, {String? baseUrl}) {
    final raw = (baseUrl ?? animeApiBaseUrl).trim();
    final uri = Uri.tryParse(raw);
    if (uri == null || !uri.isAbsolute || uri.host.isEmpty || uri.scheme != 'https') {
      throw const FormatException('Anime API base URL must be an absolute HTTPS URL.');
    }
    return uri.replace(
      queryParameters: queryParameters.map((key, value) => MapEntry(key, '$value')),
    );
  }

  static Uri? get backendBaseUri {
    final raw = backendApiBaseUrl.trim();
    if (raw.isEmpty) return null;
    final parsed = Uri.tryParse(raw);
    if (parsed == null ||
        !parsed.isAbsolute ||
        parsed.host.isEmpty ||
        (parsed.scheme != 'https' && !isLocalDevelopmentHost(parsed.host))) {
      return null;
    }
    final path = parsed.path.endsWith('/') ? parsed.path : '${parsed.path}/';
    return parsed.replace(path: path, query: null, fragment: null);
  }

  static bool get hasBackend => backendBaseUri != null;

  static bool isLocalDevelopmentHost(String host) =>
      host == 'localhost' || host == '127.0.0.1' || host == '10.0.2.2';

  static Uri backendUri(
    String path, {
    Map<String, Object?> queryParameters = const {},
  }) {
    final base = backendBaseUri;
    if (base == null) {
      throw StateError(
        'AnimeKu account services are not configured. Set BACKEND_API_BASE_URL '
        'to the HTTPS backend API root (for example, https://your-api.example/api).',
      );
    }
    final relativePath = path.startsWith('/') ? path.substring(1) : path;
    final uri = base.resolve(relativePath);
    if (queryParameters.isEmpty) return uri;
    return uri.replace(
      queryParameters: queryParameters.map((key, value) => MapEntry(key, '$value')),
    );
  }

  static Uri get backendSocketOrigin {
    final base = backendBaseUri;
    if (base == null) {
      throw StateError('Community service is unavailable until BACKEND_API_BASE_URL is configured.');
    }
    return Uri(scheme: base.scheme, host: base.host, port: base.hasPort ? base.port : null);
  }
}
