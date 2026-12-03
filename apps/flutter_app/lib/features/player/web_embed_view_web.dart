import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

int _viewSequence = 0;

Widget buildWebEmbedView(String url) => _WebEmbedView(url: url);

class _WebEmbedView extends StatefulWidget {
  const _WebEmbedView({required this.url});

  final String url;

  @override
  State<_WebEmbedView> createState() => _WebEmbedViewState();
}

class _WebEmbedViewState extends State<_WebEmbedView> {
  late final String _viewType;

  @override
  void initState() {
    super.initState();
    _viewType = 'animeku-episode-embed-${_viewSequence++}';
    final uri = Uri.parse(widget.url);
    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int viewId) {
      final frame = web.HTMLIFrameElement()
        ..src = uri.toString()
        ..title = 'Anime episode player'
        ..allow = 'autoplay; fullscreen; picture-in-picture; encrypted-media'
        ..allowFullscreen = true
        ..style.border = '0'
        ..style.width = '100%'
        ..style.height = '100%';
      // Embedded catalog sources are untrusted cross-origin pages. Sandbox
      // scripts and presentation while preventing top-level navigation.
      frame.setAttribute('sandbox', 'allow-scripts allow-presentation');
      return frame;
    });
  }

  @override
  Widget build(BuildContext context) => HtmlElementView(viewType: _viewType);
}
