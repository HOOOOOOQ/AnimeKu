import 'package:flutter_test/flutter_test.dart';
import 'package:animeku/services/api_config.dart';

void main() {
  group('API endpoint configuration', () {
    test('defaults anime catalog to absolute HTTPS endpoint', () {
      final uri = ApiConfig.animeUri({'popular': 1, 'page': 1});
      expect(uri.toString(), 'https://api.nexadev.my.id/animasu?popular=1&page=1');
    });

    test('uses query parameters without pre-encoding source links', () {
      const source = 'https://catalog.example/anime/item?lang=en&part=2';
      final uri = ApiConfig.animeUri({'details': source});
      expect(uri.queryParameters['details'], source);
      expect(uri.queryParametersAll['details'], [source]);
    });

    test('rejects relative and non-HTTPS catalog base URLs for Android-safe config', () {
      expect(() => ApiConfig.animeUri({'popular': 1}, baseUrl: '/api'), throwsFormatException);
      expect(() => ApiConfig.animeUri({'popular': 1}, baseUrl: 'http://catalog.example/animasu'), throwsFormatException);
    });

    test('backend routes fail with an actionable message if not configured', () {
      if (!ApiConfig.hasBackend) {
        expect(() => ApiConfig.backendUri('member/profile'), throwsStateError);
      }
    });
  });
}
