import 'package:flutter_test/flutter_test.dart';
import 'package:animeku/models/anime.dart';

void main() {
  group('Anime catalog model parsing', () {
    test('maps catalog fields and preserves the source detail URL', () {
      final anime = Anime.fromJson({
        'title': 'Jujutsu Kaisen',
        'link': 'https://catalog.example/anime/jujutsu-kaisen',
        'image': 'https://images.example/jujutsu.jpg',
        'latestEpisode': 'Episode 8',
        'type': 'TV',
        'rating': 8.2,
      });
      expect(anime.title, 'Jujutsu Kaisen');
      expect(anime.url, 'https://catalog.example/anime/jujutsu-kaisen');
      expect(anime.image, 'https://images.example/jujutsu.jpg');
      expect(anime.latestEpisode, 'Episode 8');
      expect(anime.rating, '8.2');
    });

    test('parses search query, total, and data.results', () {
      final result = AnimeSearchResponse.fromJson({
        'success': true,
        'data': {
          'query': 'jujutsu kaisen',
          'total': 2,
          'results': [
            {'title': 'One', 'link': 'https://catalog.example/one'},
            {'title': 'Two', 'link': 'https://catalog.example/two', 'rating': null},
          ],
        },
      });
      expect(result.query, 'jujutsu kaisen');
      expect(result.total, 2);
      expect(result.results.map((anime) => anime.title), ['One', 'Two']);
      expect(result.results.last.rating, isEmpty);
    });

    test('parses anime details and episodeUrl fields', () {
      final result = AnimeDetails.fromJson({
        'success': true,
        'data': {
          'title': 'Example Series',
          'url': 'https://catalog.example/series',
          'image': 'https://images.example/series.jpg',
          'info': {'studio': 'Example Studio'},
          'genres': ['Action', {'name': 'Fantasy'}],
          'sinopsis': 'A colorful adventure.',
          'rating': 8.4,
          'totalEpisodes': '12',
          'episodes': [
            {
              'episode': 'Episode 1',
              'title': 'Beginning',
              'episodeUrl': 'https://catalog.example/series/episode-1',
              'date': '2026-01-02',
            },
          ],
        },
      });
      expect(result.title, 'Example Series');
      expect(result.genres, ['Action', 'Fantasy']);
      expect(result.totalEpisodes, 12);
      expect(result.episodes.single.episodeUrl, 'https://catalog.example/series/episode-1');
    });

    test('parses grouped schedules including the All group', () {
      final result = AnimeSchedule.fromJson({
        'success': true,
        'data': {
          'totalDays': 2,
          'schedule': {
            'Monday': {
              'animeList': [
                {'title': 'Monday show', 'link': 'https://catalog.example/monday'},
              ],
            },
            'All': [
              {'title': 'All-week show', 'link': 'https://catalog.example/all'},
            ],
            'Empty': [],
          },
        },
      });
      expect(result.totalDays, 2);
      expect(result.schedule.keys, containsAll(['Monday', 'All']));
      expect(result.schedule['All']!.single.title, 'All-week show');
      expect(result.schedule.containsKey('Empty'), isFalse);
    });

    test('detects direct video, Blogger embed, HTTPS embed, and unsupported sources', () {
      expect(classifyAnimeStream('https://cdn.example/episode.m3u8'), AnimeStreamSourceType.directVideo);
      expect(classifyAnimeStream('https://blogger.com/video.g?token=x'), AnimeStreamSourceType.bloggerEmbed);
      expect(classifyAnimeStream('https://player.example/embed/123'), AnimeStreamSourceType.httpsEmbed);
      expect(classifyAnimeStream('http://player.example/embed/123'), AnimeStreamSourceType.unsupported);
    });

    test('parses stream info and ignores null alternative links', () {
      final result = AnimeStream.fromJson({
        'success': true,
        'data': {
          'streamUrl': 'https://blogger.com/video.g?token=x',
          'alternativeLinks': [null, {'url': 'https://cdn.example/backup.mp4'}],
          'episodeInfo': {'title': 'Episode 4', 'heading': 'The journey'},
        },
      });
      expect(result.episodeTitle, 'Episode 4');
      expect(result.episodeHeading, 'The journey');
      expect(result.sourceType, AnimeStreamSourceType.bloggerEmbed);
      expect(result.alternativeLinks, ['https://cdn.example/backup.mp4']);
    });

    test('returns an empty list for unsupported shapes and null fields', () {
      expect(animeList({'data': {'schedule': null}}), isEmpty);
      expect(animeList(null), isEmpty);
    });
  });
}
