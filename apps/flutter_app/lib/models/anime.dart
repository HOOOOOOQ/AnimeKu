class Anime {
  const Anime({required this.title, this.url = '', this.image = '', this.latestEpisode = '', this.type = '', this.rating = ''});
  final String title, url, image, latestEpisode, type, rating;
  factory Anime.fromJson(Map<String, dynamic> json) => Anime(
    title: _text(json['title'] ?? json['name'] ?? json['animeTitle']),
    url: _text(json['link'] ?? json['url'] ?? json['animeUrl']),
    image: _text(json['image'] ?? json['poster'] ?? json['thumbnail']),
    latestEpisode: _text(json['latestEpisode'] ?? json['episode'] ?? json['latest_episode']),
    type: _text(json['type'] ?? json['status']), rating: _text(json['rating'] ?? json['score']),
  );
  static String _text(dynamic value) => value == null ? '' : value.toString();
}

List<Anime> animeList(dynamic response) {
  if (response is! Map) return const [];
  final data = response['data'];
  dynamic values;
  if (data is Map) values = data['animeList'] ?? data['results'] ?? data['resultsList'] ?? data['anime'];
  if (values is! List) values = response['results'];
  if (values is! List) return const [];
  return values.whereType<Map>().map((item) => Anime.fromJson(Map<String, dynamic>.from(item))).where((anime) => anime.title.isNotEmpty).toList();
}
