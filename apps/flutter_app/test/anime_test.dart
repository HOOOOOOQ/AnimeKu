import 'package:flutter_test/flutter_test.dart';
import 'package:animeku/models/anime.dart';

void main() {
  group('Anime API mapping', () {
    test('maps catalog fields without changing source urls', () {
      final anime = Anime.fromJson({'title': 'Example', 'link': 'https://catalog.example/anime/x', 'image': 'https://img.example/x.jpg', 'latestEpisode': 'Episode 8', 'type': 'TV', 'rating': '8.2'});
      expect(anime.title, 'Example');
      expect(anime.url, 'https://catalog.example/anime/x');
      expect(anime.latestEpisode, 'Episode 8');
    });
    test('reads API catalog list from data.animeList', () {
      final items = animeList({'success': true, 'data': {'animeList': [{'title': 'One', 'link': 'https://catalog.example/one'}, {'title': 'Two'}]}});
      expect(items.map((item) => item.title), ['One', 'Two']);
    });
    test('returns an empty list for unsupported response shape', () {
      expect(animeList({'data': {'schedule': []}}), isEmpty);
    });
  });
}
