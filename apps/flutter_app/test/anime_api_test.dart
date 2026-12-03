import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:animeku/services/anime_api.dart';

void main() {
  group('AnimeApi requests', () {
    test('popular catalog request is absolute HTTPS and has expected query', () async {
      final adapter = _FakeAdapter((_) => {
            'success': true,
            'data': {
              'page': 1,
              'total': 1,
              'animeList': [
                {'title': 'Popular', 'link': 'https://catalog.example/popular'},
              ],
            },
          });
      final api = AnimeApi(dio: _dio(adapter));

      final result = await api.browse('popular');

      expect(adapter.request!.uri.origin, 'https://api.nexadev.my.id');
      expect(adapter.request!.uri.path, '/animasu');
      expect(adapter.request!.uri.queryParameters, {'popular': '1', 'page': '1'});
      expect(result.single.title, 'Popular');
    });

    test('ongoing and completed browse use their exact query keys and pages', () async {
      for (final category in ['ongoing', 'completed']) {
        final adapter = _FakeAdapter((_) => {
              'success': true,
              'data': {'page': 3, 'total': 1, 'animeList': [{'title': category}]},
            });
        final result = await AnimeApi(dio: _dio(adapter)).browse(category, page: 3);
        expect(adapter.request!.uri.queryParameters, {category: '1', 'page': '3'});
        expect(result.single.title, category);
      }
    });

    test('search uses Dio query parameters and returns data.results', () async {
      final adapter = _FakeAdapter((_) => {
            'success': true,
            'data': {
              'query': 'jujutsu kaisen',
              'total': 1,
              'results': [
                {'title': 'Jujutsu Kaisen', 'link': 'https://catalog.example/jjk'},
              ],
            },
          });
      final api = AnimeApi(dio: _dio(adapter));

      final result = await api.searchResponse('jujutsu kaisen');

      expect(adapter.request!.uri.queryParameters['search'], 'jujutsu kaisen');
      expect(result.results.single.url, 'https://catalog.example/jjk');
    });

    test('details passes original URL exactly once through queryParameters', () async {
      const source = 'https://catalog.example/anime/x?season=2&dub=sub';
      final adapter = _FakeAdapter((_) => {
            'success': true,
            'data': {'title': 'Example', 'url': source},
          });
      final api = AnimeApi(dio: _dio(adapter));

      await api.details(source);

      expect(adapter.request!.uri.queryParameters['details'], source);
    });

    test('stream sends the original episode URL and parses Blogger page response', () async {
      const episode = 'https://catalog.example/episode/x?sub=1&lang=en';
      final adapter = _FakeAdapter((_) => {
            'success': true,
            'data': {
              'streamUrl': 'https://blogger.com/video.g?token=x',
              'alternativeLinks': [],
              'episodeInfo': {'title': 'Episode 7', 'heading': 'The arrival'},
            },
          });
      final result = await AnimeApi(dio: _dio(adapter)).streamModel(episode);
      expect(adapter.request!.uri.queryParameters['stream'], episode);
      expect(result.sourceType.name, 'bloggerEmbed');
      expect(result.episodeTitle, 'Episode 7');
    });

    test('schedule sends schedule=1 and preserves grouped keys including All', () async {
      final adapter = _FakeAdapter((_) => {
            'success': true,
            'data': {
              'totalDays': 1,
              'schedule': {
                'All': [{'title': 'All day', 'link': 'https://catalog.example/all'}],
              },
            },
          });
      final result = await AnimeApi(dio: _dio(adapter)).scheduleModel();
      expect(adapter.request!.uri.queryParameters, {'schedule': '1'});
      expect(result.schedule['All']!.single.title, 'All day');
    });

    test('reports API error envelopes and HTTP status without crashing pages', () async {
      final apiError = AnimeApi(dio: _dio(_FakeAdapter((_) => {
            'success': false,
            'message': 'Catalog maintenance',
            'data': null,
          })));
      await expectLater(apiError.browse('popular'), throwsA(isA<AnimeApiException>()));

      final httpError = AnimeApi(
        dio: _dio(_FakeAdapter((_) => {'error': 'unavailable'}, statusCode: 503)),
      );
      await expectLater(
        httpError.browse('popular'),
        throwsA(isA<AnimeApiException>().having((error) => error.statusCode, 'statusCode', 503)),
      );
    });
  });
}

Dio _dio(_FakeAdapter adapter) => Dio()..httpClientAdapter = adapter;

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.body, {this.statusCode = 200});

  final Map<String, dynamic> Function(RequestOptions request) body;
  final int statusCode;
  RequestOptions? request;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    request = options;
    return ResponseBody.fromString(
      jsonEncode(body(options)),
      statusCode,
      headers: {Headers.contentTypeHeader: ['application/json']},
    );
  }

  @override
  void close({bool force = false}) {}
}
