import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../core/animeku_app.dart';
import '../../models/anime.dart';
import 'web_embed_view.dart';
import 'comments_section.dart';

class PlayerPage extends ConsumerStatefulWidget {
  const PlayerPage({super.key, required this.url, required this.animeUrl, required this.animeTitle, required this.image, required this.episodeTitle});
  final String url, animeUrl, animeTitle, image, episodeTitle;
  @override ConsumerState<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends ConsumerState<PlayerPage> {
  late Future<Map<String, dynamic>> _future;
  VideoPlayerController? _video;
  WebViewController? _embed;
  Timer? _progressTimer;
  String? _embedUrl;
  String _episodeTitle = '';
  bool _videoFailed = false, _videoLoading = false, _embedFailed = false, _embedLoading = false, _fullscreen = false, _saving = false;
  int _lastSavedSecond = -1;

  @override void initState() { super.initState(); _future = ref.read(animeApiProvider).stream(widget.url); }
  @override void dispose() {
    _progressTimer?.cancel();
    _video?.dispose();
    if (_fullscreen) {
      unawaited(SystemChrome.setPreferredOrientations(const [DeviceOrientation.portraitUp]));
      unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    }
    super.dispose();
  }

  Future<void> _loadDirect(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https' || !_directVideo(url) || _videoLoading) return;
    _videoLoading = true;
    _videoFailed = false;
    final controller = VideoPlayerController.networkUrl(uri);
    try {
      await controller.initialize();
      await controller.setLooping(false);
      if (!mounted) { await controller.dispose(); return; }
      setState(() { _video = controller; _videoLoading = false; });
      await _resume(controller);
      _progressTimer?.cancel();
      _progressTimer = Timer.periodic(const Duration(seconds: 15), (_) => _saveProgress());
      controller.addListener(() {
        if (controller.value.hasError && mounted && !_videoFailed) setState(() => _videoFailed = true);
      });
    } catch (error) {
      await controller.dispose();
      if (mounted) setState(() { _videoFailed = true; _videoLoading = false; });
      debugPrint('Direct stream initialization failed: $error');
    }
  }

  Future<void> _resume(VideoPlayerController controller) async {
    if (widget.animeUrl.isEmpty) return;
    try {
      final history = await ref.read(memberApiProvider).history();
      final matches = history.where((item) => item['episodeUrl'] == widget.url).toList();
      if (matches.isEmpty || !mounted) return;
      final saved = matches.first;
      final duration = controller.value.duration;
      final progress = (saved['progress'] as num?)?.toDouble() ?? 0;
      if (progress > 0 && progress < .95 && duration > Duration.zero) {
        await controller.seekTo(Duration(milliseconds: (duration.inMilliseconds * progress).round()));
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Resumed from your last saved position.')));
      }
    } catch (error) { debugPrint('Could not restore watch position: $error'); }
  }

  Future<void> _saveProgress() async {
    final controller = _video;
    if (controller == null || !controller.value.isInitialized || widget.animeUrl.isEmpty || _saving) return;
    final duration = controller.value.duration.inSeconds;
    final current = controller.value.position.inSeconds;
    if (duration <= 0 || current <= 0 || current - _lastSavedSecond < 12) return;
    _saving = true;
    try {
      final result = await ref.read(memberApiProvider).saveWatch(animeUrl: widget.animeUrl, animeTitle: widget.animeTitle, image: widget.image, episodeUrl: widget.url, episodeTitle: _episodeTitle.isEmpty ? widget.episodeTitle : _episodeTitle, progress: current / duration, duration: duration);
      _lastSavedSecond = current;
      final levelUp = result['levelUp'];
      if (levelUp is Map && mounted) _showLevelUp(Map<String, dynamic>.from(levelUp));
    } catch (error) { debugPrint('Watch progress not saved (login/network may be required): $error'); }
    finally { _saving = false; }
  }

  void _showLevelUp(Map<String, dynamic> data) {
    showDialog<void>(context: context, builder: (context) => Dialog(child: Padding(padding: const EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, children: [TweenAnimationBuilder<double>(tween: Tween(begin: .5, end: 1), duration: const Duration(milliseconds: 500), curve: Curves.elasticOut, builder: (_, scale, child) => Transform.scale(scale: scale, child: child), child: const Icon(Icons.auto_awesome, size: 66, color: Color(0xffffd166))), const SizedBox(height: 12), const Text('LEVEL UP!', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 25, color: Color(0xffc4b5fd))), Text('Level ${data['level']} · ${data['title']}', textAlign: TextAlign.center), const SizedBox(height: 18), FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Awesome'))]))));
  }

  bool _directVideo(String raw) => classifyAnimeStream(raw) == AnimeStreamSourceType.directVideo;

  void _configureEmbed(String raw) {
    final uri = Uri.tryParse(raw);
    final sourceType = classifyAnimeStream(raw);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        sourceType == AnimeStreamSourceType.directVideo ||
        sourceType == AnimeStreamSourceType.unsupported ||
        _embedUrl == raw) return;
    _embedUrl = raw;
    _embedFailed = false;
    _embedLoading = true;
    if (kIsWeb) {
      // Flutter Web has no WebView plugin here; use the isolated HTML iframe
      // implementation instead of a native WebView platform widget.
      _embedLoading = false;
      return;
    }
    _embed = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(NavigationDelegate(
        onNavigationRequest: (request) {
          final target = Uri.tryParse(request.url);
          return target != null && target.scheme == 'https' && target.host.isNotEmpty
              ? NavigationDecision.navigate
              : NavigationDecision.prevent;
        },
        onPageFinished: (_) {
          if (mounted) setState(() => _embedLoading = false);
        },
        onWebResourceError: (error) {
          if ((error.isForMainFrame ?? true) && mounted) {
            setState(() { _embedFailed = true; _embedLoading = false; });
          }
        },
      ))
      ..loadRequest(uri);
  }

  Future<void> _retryDirect(String raw) async {
    await _video?.dispose();
    if (mounted) setState(() { _video = null; _videoFailed = false; });
    await _loadDirect(raw);
  }

  Future<void> _toggleFullscreen() async {
    _fullscreen = !_fullscreen;
    if (_fullscreen) {
      await SystemChrome.setPreferredOrientations(const [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    } else {
      await SystemChrome.setPreferredOrientations(const [DeviceOrientation.portraitUp]);
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
    if (mounted) setState(() {});
  }

  @override Widget build(BuildContext context) => Scaffold(appBar: _fullscreen ? null : AppBar(title: Text(_episodeTitle.isEmpty ? widget.episodeTitle : _episodeTitle)), body: FutureBuilder<Map<String, dynamic>>(future: _future, builder: (context, snapshot) {
    if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
    if (snapshot.hasError) return _error('Could not load stream details: ${snapshot.error}', () => setState(() => _future = ref.read(animeApiProvider).stream(widget.url)));
    final stream = AnimeStream.fromJson(snapshot.data ?? {});
    final streamUrl = stream.streamUrl;
    final displayTitle = stream.episodeTitle.isNotEmpty
        ? stream.episodeTitle
        : stream.episodeHeading.isNotEmpty
            ? stream.episodeHeading
            : widget.episodeTitle;
    if (_episodeTitle != displayTitle && displayTitle.isNotEmpty) _episodeTitle = displayTitle;
    if (_video == null && !_videoFailed && !_videoLoading && _directVideo(streamUrl)) {
      unawaited(_loadDirect(streamUrl));
    }
    if (stream.sourceType == AnimeStreamSourceType.bloggerEmbed ||
        stream.sourceType == AnimeStreamSourceType.httpsEmbed) {
      _configureEmbed(streamUrl);
    }
    return LayoutBuilder(builder: (context, constraints) {
      final wide = constraints.maxWidth > 900;
      final Widget player;
      if (_videoFailed || _embedFailed) {
        player = _unavailable(streamUrl, embedFailed: _embedFailed);
      } else if (_video != null && _video!.value.isInitialized) {
        player = _videoSurface();
      } else if (_videoLoading || _embedLoading) {
        player = const Center(child: CircularProgressIndicator());
      } else if (kIsWeb && _embedUrl != null) {
        player = buildWebEmbedView(_embedUrl!);
      } else if (_embed != null) {
        player = WebViewWidget(controller: _embed!);
      } else {
        player = _unavailable(streamUrl);
      }
      return ListView(padding: EdgeInsets.all(wide ? 24 : 14), children: [
        if (displayTitle.isNotEmpty && !_fullscreen) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(displayTitle, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800))),
        Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1180), child: Column(children: [AspectRatio(aspectRatio: 16 / 9, child: ClipRRect(borderRadius: BorderRadius.circular(16), child: player)), const SizedBox(height: 8), Row(children: [if (_video != null) ValueListenableBuilder<VideoPlayerValue>(valueListenable: _video!, builder: (context, value, _) => IconButton.filled(onPressed: () => value.isPlaying ? _video!.pause() : _video!.play(), icon: Icon(value.isPlaying ? Icons.pause : Icons.play_arrow))), if (_video != null) Expanded(child: VideoProgressIndicator(_video!, allowScrubbing: true, padding: const EdgeInsets.symmetric(vertical: 12), colors: const VideoProgressColors(playedColor: Color(0xffa855f7)))), const Spacer(), IconButton(tooltip: _fullscreen ? 'Exit full screen' : 'Full screen', onPressed: _toggleFullscreen, icon: Icon(_fullscreen ? Icons.fullscreen_exit : Icons.fullscreen)), if (_videoFailed) IconButton(tooltip: 'Retry stream', onPressed: () => _retryDirect(streamUrl), icon: const Icon(Icons.refresh))])]))) ,
        if (kIsWeb && _embedUrl != null && !_fullscreen)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => _open(_embedUrl!),
              icon: const Icon(Icons.open_in_new),
              label: const Text('Open source separately'),
            ),
          ),
        if (!_fullscreen) ...[const SizedBox(height: 14), Text(widget.animeTitle, style: const TextStyle(fontWeight: FontWeight.w700)), const SizedBox(height: 6), const Text('Stream playback depends on the format and source host. Animeku does not download content or bypass DRM.', style: TextStyle(color: Colors.white54, fontSize: 12)), if (stream.alternativeLinks.isNotEmpty) ...[const SizedBox(height: 18), const Text('Alternative sources', style: TextStyle(fontWeight: FontWeight.bold)), ...stream.alternativeLinks.asMap().entries.map((entry) => ListTile(title: Text('Alternative source ${entry.key + 1}'), trailing: const Icon(Icons.open_in_new), onTap: () => _open(entry.value)))]],
        if (!_fullscreen) EpisodeComments(animeUrl: widget.animeUrl, episodeUrl: widget.url),
      ]);
    });
  }));

  Widget _videoSurface() => VideoPlayer(_video!);
  Widget _unavailable(String stream, {bool embedFailed = false}) {
    final uri = Uri.tryParse(stream);
    final canOpen = uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
    final message = _videoFailed
        ? 'This video could not be played by the native player.'
        : embedFailed
            ? kIsWeb
                ? 'This embed cannot be displayed inside the web app. Open the source in a new tab to continue.'
                : 'The embedded source did not load. Try again or open it in your browser.'
            : stream.isEmpty
                ? 'The catalog did not return a stream URL for this episode.'
                : classifyAnimeStream(stream) == AnimeStreamSourceType.unsupported
                    ? 'This source is not a supported HTTPS video or embed.'
                    : 'The stream is ready, but its player could not be initialized.';
    return ColoredBox(
      color: const Color(0xff13141d),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(embedFailed || _videoFailed ? Icons.error_outline : Icons.play_circle_outline, size: 45, color: Colors.white60),
              const SizedBox(height: 8),
              Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
              if (stream.isNotEmpty)
                Wrap(
                  alignment: WrapAlignment.center,
                  children: [
                    if (_directVideo(stream))
                      TextButton.icon(onPressed: () => _retryDirect(stream), icon: const Icon(Icons.refresh), label: const Text('Retry player')),
                    if (embedFailed && _embedUrl != null && !kIsWeb)
                      TextButton.icon(
                        onPressed: () {
                          setState(() { _embedUrl = null; _embed = null; _embedFailed = false; _embedLoading = true; });
                          _configureEmbed(stream);
                        },
                        icon: const Icon(Icons.refresh),
                        label: const Text('Retry embed'),
                      ),
                    if (canOpen)
                      TextButton.icon(onPressed: () => _open(stream), icon: const Icon(Icons.open_in_new), label: const Text('Open source')),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
  Widget _error(String message, VoidCallback retry) => Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.cloud_off, size: 45), const SizedBox(height: 12), Text(message, textAlign: TextAlign.center), TextButton.icon(onPressed: retry, icon: const Icon(Icons.refresh), label: const Text('Retry'))])));
  Future<void> _open(String raw) async { final uri = Uri.tryParse(raw); if (uri != null && uri.scheme == 'https' && await canLaunchUrl(uri)) await launchUrl(uri, mode: LaunchMode.externalApplication); }
}
