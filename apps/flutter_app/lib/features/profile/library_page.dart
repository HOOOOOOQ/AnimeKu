import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/animeku_app.dart';

class LibraryPage extends ConsumerStatefulWidget {
  const LibraryPage({super.key, required this.favorites});
  final bool favorites;
  @override ConsumerState<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends ConsumerState<LibraryPage> {
  late Future<List<Map<String, dynamic>>> _future;

  Future<List<Map<String, dynamic>>> _loadItems() => widget.favorites
      ? ref.read(memberApiProvider).favorites()
      : ref.read(memberApiProvider).history();

  @override
  void initState() {
    super.initState();
    _future = _loadItems();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.favorites ? 'My Favorites' : 'Watch History'),
      actions: [IconButton(onPressed: () => setState(() => _future = _loadItems()), icon: const Icon(Icons.refresh))],
    ),
    body: FutureBuilder<List<Map<String, dynamic>>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('Sign in to access your personal library.'),
                const SizedBox(height: 12),
                FilledButton(onPressed: () => context.push('/login'), child: const Text('Continue with Google')),
              ]),
            ),
          );
        }
        final items = snapshot.data ?? [];
        if (items.isEmpty) {
          return Center(child: Text(widget.favorites ? 'Your favorites will show up here.' : 'Your watch history is empty.'));
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final item = items[index];
            final title = '${item['title'] ?? item['animeTitle'] ?? 'Anime'}';
            final image = '${item['image'] ?? ''}';
            final url = '${item['animeUrl'] ?? ''}';
            return Card(
              child: ListTile(
                leading: SizedBox(
                  width: 52,
                  height: 72,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: image.isEmpty
                        ? const ColoredBox(color: Color(0xff181824), child: Icon(Icons.movie_outlined))
                        : CachedNetworkImage(
                            imageUrl: image,
                            fit: BoxFit.cover,
                            errorWidget: (_, __, ___) => const Icon(Icons.broken_image_outlined),
                          ),
                  ),
                ),
                title: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis),
                subtitle: Text(widget.favorites
                    ? 'Saved to your list'
                    : '${item['episodeTitle'] ?? 'Episode'}  ·  ${(100 * ((item['progress'] as num?)?.toDouble() ?? 0)).round()}% watched'),
                onTap: url.isEmpty ? null : () => context.push('/anime?url=${Uri.encodeComponent(url)}'),
                trailing: widget.favorites
                    ? IconButton(
                        onPressed: () async {
                          await ref.read(memberApiProvider).removeFavorite(url);
                          if (mounted) setState(() => _future = _loadItems());
                        },
                        icon: const Icon(Icons.delete_outline),
                      )
                    : null,
              ),
            );
          },
        );
      },
    ),
  );
}
