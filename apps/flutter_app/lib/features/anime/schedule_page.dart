import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/animeku_app.dart';
import '../../core/liquid_glass.dart';
import '../../models/anime.dart';

class SchedulePage extends ConsumerStatefulWidget {
  const SchedulePage({super.key});
  @override ConsumerState<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends ConsumerState<SchedulePage> {
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = ref.read(animeApiProvider).schedule();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Release schedule'),
        actions: [
          IconButton(
            onPressed: () => setState(() => _future = ref.read(animeApiProvider).schedule()),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off_rounded, size: 42),
                    const SizedBox(height: 12),
                    const Text('Could not load the release schedule.', textAlign: TextAlign.center),
                    const SizedBox(height: 8),
                    Text('${snapshot.error}', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white60)),
                    TextButton.icon(
                      onPressed: () => setState(() => _future = ref.read(animeApiProvider).schedule()),
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Try again'),
                    ),
                  ],
                ),
              ),
            );
          }
          final groups = _groups(snapshot.data ?? {});
          if (groups.isEmpty) {
            return const Center(child: Text('No schedule data was provided.'));
          }
          return ListView(
            padding: const EdgeInsets.all(18),
            children: groups.entries.map((entry) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(entry.key, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  ),
                  ...entry.value.map((anime) => Card(
                    child: ListTile(
                      leading: SizedBox(
                        width: 46,
                        height: 60,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(7),
                          child: AnimePoster(imageUrl: anime.image),
                        ),
                      ),
                      title: Text(anime.title),
                      subtitle: Text(anime.latestEpisode.isEmpty ? anime.type : anime.latestEpisode),
                      onTap: anime.url.isEmpty
                          ? null
                          : () => context.push('/anime?url=${Uri.encodeComponent(anime.url)}'),
                      trailing: const Icon(Icons.chevron_right),
                    ),
                  )),
                  const SizedBox(height: 22),
                ],
              );
            }).toList(),
          );
        },
      ),
    );
  }

  Map<String, List<Anime>> _groups(Map<String, dynamic> response) {
    dynamic current = response;
    for (var i = 0; i < 3 && current is Map && current['data'] is Map; i++) {
      current = current['data'];
    }
    final dynamic schedule = current is Map ? current['schedule'] : null;
    final result = <String, List<Anime>>{};

    List<Anime> convert(dynamic value) {
      final list = value is List ? value : <dynamic>[];
      return list
          .whereType<Map>()
          .map((item) => Anime.fromJson(Map<String, dynamic>.from(item)))
          .where((anime) => anime.title.isNotEmpty)
          .toList();
    }

    if (schedule is Map) {
      for (final entry in schedule.entries) {
        final value = entry.value;
        final items = value is Map
            ? value['animeList'] ?? value['list'] ?? value['items'] ?? value['anime']
            : value;
        result['${entry.key}'] = convert(items);
      }
    } else if (schedule is List) {
      for (final value in schedule.whereType<Map>()) {
        final day = '${value['day'] ?? value['hari'] ?? value['scheduleDay'] ?? ''}'.trim();
        final items = value['animeList'] ?? value['list'] ?? value['items'];
        if (items is List) {
          result.putIfAbsent(day.isEmpty ? 'Schedule' : day, () => []).addAll(convert(items));
        } else {
          final anime = Anime.fromJson(Map<String, dynamic>.from(value));
          if (anime.title.isNotEmpty) {
            result.putIfAbsent(day.isEmpty ? 'Schedule' : day, () => []).add(anime);
          }
        }
      }
    }
    result.removeWhere((_, items) => items.isEmpty);
    return result;
  }
}
