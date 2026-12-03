class Anime {
  const Anime({
    required this.title,
    this.url = '',
    this.image = '',
    this.latestEpisode = '',
    this.type = '',
    this.rating = '',
  });

  final String title;
  final String url;
  final String image;
  final String latestEpisode;
  final String type;
  final String rating;

  factory Anime.fromJson(Map<String, dynamic> json) => Anime(
        title: _text(json['title'] ?? json['name'] ?? json['animeTitle'] ?? json['animeName']),
        url: _text(json['link'] ?? json['url'] ?? json['animeUrl']),
        image: _text(json['image'] ?? json['imageUrl'] ?? json['poster'] ?? json['posterUrl'] ?? json['thumbnail'] ?? json['thumbnailUrl']),
        latestEpisode: _text(json['latestEpisode'] ?? json['episode'] ?? json['latest_episode']),
        type: _text(json['type'] ?? json['status']),
        rating: _text(json['rating'] ?? json['score']),
      );
}

class AnimeSearchResponse {
  const AnimeSearchResponse({required this.query, required this.total, required this.results});

  final String query;
  final int total;
  final List<Anime> results;

  factory AnimeSearchResponse.fromJson(Map<String, dynamic> json) {
    final data = _dataMap(json);
    final values = data['results'] ?? data['animeList'];
    return AnimeSearchResponse(
      query: _text(data['query']),
      total: _integer(data['total']) ?? (values is List ? values.length : 0),
      results: _animeItems(values),
    );
  }
}

class AnimeEpisode {
  const AnimeEpisode({
    required this.episode,
    required this.title,
    required this.episodeUrl,
    required this.date,
  });

  final String episode;
  final String title;
  final String episodeUrl;
  final String date;

  factory AnimeEpisode.fromJson(Map<String, dynamic> json) => AnimeEpisode(
        episode: _text(json['episode'] ?? json['number']),
        title: _text(json['title'] ?? json['heading'] ?? json['episode']),
        episodeUrl: _text(json['episodeUrl'] ?? json['link'] ?? json['url']),
        date: _text(json['date'] ?? json['releasedAt']),
      );
}

class AnimeDetails {
  const AnimeDetails({
    required this.title,
    required this.url,
    required this.image,
    required this.info,
    required this.genres,
    required this.sinopsis,
    required this.rating,
    required this.totalEpisodes,
    required this.episodes,
  });

  final String title;
  final String url;
  final String image;
  final Map<String, dynamic> info;
  final List<String> genres;
  final String sinopsis;
  final String rating;
  final int? totalEpisodes;
  final List<AnimeEpisode> episodes;

  factory AnimeDetails.fromJson(Map<String, dynamic> json) {
    final data = _dataMap(json);
    final rawInfo = data['info'];
    final info = rawInfo is Map ? Map<String, dynamic>.from(rawInfo) : <String, dynamic>{};
    final genresValue = data['genres'] ?? info['genres'];
    final genres = genresValue is List
        ? genresValue.map((item) => _text(item is Map ? item['name'] : item)).where((item) => item.isNotEmpty).toList()
        : <String>[];
    return AnimeDetails(
      title: _text(data['title'] ?? info['title']),
      url: _text(data['url'] ?? data['link']),
      image: _text(data['image'] ?? data['imageUrl'] ?? data['poster'] ?? data['posterUrl'] ?? info['image'] ?? info['imageUrl'] ?? info['poster']),
      info: info,
      genres: genres,
      sinopsis: _text(data['sinopsis'] ?? data['synopsis'] ?? data['description']),
      rating: _text(data['rating'] ?? info['rating']),
      totalEpisodes: _integer(data['totalEpisodes'] ?? info['totalEpisodes']),
      episodes: _animeEpisodeItems(data['episodes'] ?? data['episodeList']),
    );
  }
}

class AnimeSchedule {
  const AnimeSchedule({required this.totalDays, required this.schedule});

  final int totalDays;
  final Map<String, List<Anime>> schedule;

  factory AnimeSchedule.fromJson(Map<String, dynamic> json) {
    final data = _dataMap(json);
    final rawSchedule = data['schedule'];
    final groups = <String, List<Anime>>{};
    if (rawSchedule is Map) {
      for (final entry in rawSchedule.entries) {
        final value = entry.value;
        final items = value is Map
            ? value['animeList'] ?? value['list'] ?? value['items'] ?? value['anime']
            : value;
        groups['${entry.key}'] = _animeItems(items);
      }
    } else if (rawSchedule is List) {
      for (final row in rawSchedule.whereType<Map>()) {
        final day = _text(row['day'] ?? row['hari'] ?? row['scheduleDay']);
        final list = row['animeList'] ?? row['list'] ?? row['items'];
        if (list is List) {
          groups.putIfAbsent(day.isEmpty ? 'Schedule' : day, () => []).addAll(_animeItems(list));
        } else {
          final anime = Anime.fromJson(Map<String, dynamic>.from(row));
          if (anime.title.isNotEmpty) groups.putIfAbsent(day.isEmpty ? 'Schedule' : day, () => []).add(anime);
        }
      }
    }
    groups.removeWhere((_, items) => items.isEmpty);
    return AnimeSchedule(
      totalDays: _integer(data['totalDays']) ?? groups.length,
      schedule: Map<String, List<Anime>>.unmodifiable({
        for (final entry in groups.entries)
          entry.key: List<Anime>.unmodifiable(entry.value),
      }),
    );
  }
}

enum AnimeStreamSourceType { directVideo, bloggerEmbed, httpsEmbed, unsupported }

class AnimeStream {
  const AnimeStream({
    required this.streamUrl,
    required this.alternativeLinks,
    required this.episodeTitle,
    required this.episodeHeading,
    required this.sourceType,
  });

  final String streamUrl;
  final List<String> alternativeLinks;
  final String episodeTitle;
  final String episodeHeading;
  final AnimeStreamSourceType sourceType;

  factory AnimeStream.fromJson(Map<String, dynamic> json) {
    final data = _dataMap(json);
    final episodeInfo = data['episodeInfo'] is Map ? Map<String, dynamic>.from(data['episodeInfo'] as Map) : <String, dynamic>{};
    final alternatives = data['alternativeLinks'];
    final url = _text(data['streamUrl']);
    return AnimeStream(
      streamUrl: url,
      alternativeLinks: alternatives is List
          ? alternatives.map((item) => _text(item is Map ? item['url'] ?? item['link'] : item)).where((item) => item.isNotEmpty).toList()
          : const [],
      episodeTitle: _text(episodeInfo['title']),
      episodeHeading: _text(episodeInfo['heading']),
      sourceType: classifyAnimeStream(url),
    );
  }
}

AnimeStreamSourceType classifyAnimeStream(String value) {
  final uri = Uri.tryParse(value);
  if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return AnimeStreamSourceType.unsupported;
  final host = uri.host.toLowerCase();
  if (host == 'blogger.com' || host.endsWith('.blogger.com') || host.endsWith('.blogspot.com')) {
    return AnimeStreamSourceType.bloggerEmbed;
  }
  final extension = uri.pathSegments.isEmpty ? '' : uri.pathSegments.last.split('.').last.toLowerCase();
  if (const {'mp4', 'm3u8', 'webm', 'mov', 'mpd'}.contains(extension)) return AnimeStreamSourceType.directVideo;
  return AnimeStreamSourceType.httpsEmbed;
}

List<Anime> animeList(dynamic response) {
  if (response is! Map) return const [];
  final rawData = response['data'];
  final data = rawData is Map ? rawData : response;
  final values = data['animeList'] ?? data['results'] ?? data['resultsList'] ?? data['anime'] ?? response['results'];
  return _animeItems(values);
}

Map<String, dynamic> _dataMap(Map<String, dynamic> json) {
  dynamic current = json;
  for (var i = 0; i < 3; i++) {
    if (current is Map && current['data'] is Map) {
      current = current['data'];
    } else {
      break;
    }
  }
  return current is Map ? Map<String, dynamic>.from(current) : <String, dynamic>{};
}

List<Anime> _animeItems(dynamic values) => values is List
    ? values.whereType<Map>().map((item) => Anime.fromJson(Map<String, dynamic>.from(item))).where((item) => item.title.isNotEmpty).toList()
    : const [];

List<AnimeEpisode> _animeEpisodeItems(dynamic values) => values is List
    ? values.whereType<Map>().map((item) => AnimeEpisode.fromJson(Map<String, dynamic>.from(item))).where((item) => item.episodeUrl.isNotEmpty || item.title.isNotEmpty).toList()
    : const [];

String _text(dynamic value) {
  if (value == null) return '';
  final text = value.toString().trim();
  return text == 'null' ? '' : text;
}

int? _integer(dynamic value) => value is num ? value.toInt() : int.tryParse(_text(value));
