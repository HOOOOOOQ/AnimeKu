import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/animeku_app.dart';

class EpisodeComments extends ConsumerStatefulWidget {
  const EpisodeComments({super.key, required this.animeUrl, required this.episodeUrl});

  final String animeUrl;
  final String episodeUrl;

  @override
  ConsumerState<EpisodeComments> createState() => _EpisodeCommentsState();
}

class _EpisodeCommentsState extends ConsumerState<EpisodeComments> {
  final _text = TextEditingController();
  late Future<List<Map<String, dynamic>>> _future;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _load() =>
      ref.read(commentsApiProvider).forEpisode(widget.episodeUrl);

  Future<void> _refresh() async {
    final next = _load();
    setState(() => _future = next);
    await next;
  }

  Future<void> _send() async {
    final content = _text.text.trim();
    if (content.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await ref.read(commentsApiProvider).add(
            animeUrl: widget.animeUrl,
            episodeUrl: widget.episodeUrl,
            content: content,
          );
      _text.clear();
      await _refresh();
    } catch (error) {
      if (!mounted) return;
      final message = error.toString();
      if (message.contains('Sign in')) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sign in with Google to post a comment.')),
        );
        context.push('/login');
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Comment could not be posted: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 26),
          const Text('Comments', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  controller: _text,
                  minLines: 1,
                  maxLines: 4,
                  maxLength: 1000,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    hintText: 'Add a comment…',
                    counterText: '',
                    prefixIcon: Icon(Icons.chat_bubble_outline_rounded),
                  ),
                  onSubmitted: (_) => _send(),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: _sending ? null : _send,
                tooltip: 'Post comment',
                icon: _sending
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.send_rounded),
              ),
            ],
          ),
          FutureBuilder<List<Map<String, dynamic>>>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.all(20),
                  child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                );
              }
              if (snapshot.hasError) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Comments need the AnimeKu backend. Configure BACKEND_API_BASE_URL to enable them.',
                        style: TextStyle(color: Colors.white60),
                      ),
                      TextButton.icon(
                        onPressed: () => setState(() => _future = _load()),
                        icon: const Icon(Icons.refresh),
                        label: const Text('Retry'),
                      ),
                    ],
                  ),
                );
              }
              final comments = snapshot.data ?? const <Map<String, dynamic>>[];
              if (comments.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 18),
                  child: Text('No comments yet. Start the conversation.', style: TextStyle(color: Colors.white54)),
                );
              }
              return Column(
                children: comments.map((comment) {
                  final author = comment['userId'] is Map
                      ? Map<String, dynamic>.from(comment['userId'] as Map)
                      : <String, dynamic>{};
                  final name = '${author['displayName'] ?? author['username'] ?? 'AnimeKu member'}';
                  final date = DateTime.tryParse('${comment['createdAt'] ?? ''}');
                  final dateLabel = date == null
                      ? ''
                      : '${date.toLocal().year}-${date.toLocal().month.toString().padLeft(2, '0')}-${date.toLocal().day.toString().padLeft(2, '0')}';
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: const Color(0xff31264a),
                      child: Text(name.isEmpty ? 'A' : name.substring(0, 1).toUpperCase()),
                    ),
                    title: Row(
                      children: [
                        Expanded(child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis)),
                        if (dateLabel.isNotEmpty)
                          Text(dateLabel, style: const TextStyle(fontSize: 11, color: Colors.white38)),
                      ],
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Text('${comment['content'] ?? ''}', style: const TextStyle(height: 1.35)),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      );
}
