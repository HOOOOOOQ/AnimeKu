import 'dart:math' as math;
import 'dart:ui';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

/// A reusable translucent surface for Animeku's Liquid Glass visual system.
class LiquidGlass extends StatelessWidget {
  const LiquidGlass({
    super.key,
    required this.child,
    this.borderRadius = 22,
    this.padding,
    this.tint = const Color(0x171b1630),
    this.borderColor = const Color(0x30ffffff),
  });

  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry? padding;
  final Color tint;
  final Color borderColor;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.lerp(tint, Colors.white, .10)!,
                  tint,
                  Color.lerp(tint, const Color(0xffa855f7), .11)!,
                ],
              ),
              borderRadius: BorderRadius.circular(borderRadius),
              border: Border.all(color: borderColor),
              boxShadow: const [
                BoxShadow(color: Color(0x26000000), blurRadius: 28, offset: Offset(0, 12)),
              ],
            ),
            child: Padding(padding: padding ?? EdgeInsets.zero, child: child),
          ),
        ),
      );
}

/// Cached poster with a colorful fallback and an explicit retry action.
class AnimePoster extends StatefulWidget {
  const AnimePoster({super.key, required this.imageUrl, this.fit = BoxFit.cover});

  final String imageUrl;
  final BoxFit fit;

  @override
  State<AnimePoster> createState() => _AnimePosterState();
}

class _AnimePosterState extends State<AnimePoster> {
  int _retry = 0;

  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(widget.imageUrl.trim());
    if (uri == null || !uri.isAbsolute || !const {'http', 'https'}.contains(uri.scheme)) {
      return const MangaPosterPlaceholder(icon: Icons.movie_outlined);
    }
    return CachedNetworkImage(
      key: ValueKey('${uri.toString()}-$_retry'),
      imageUrl: uri.toString(),
      fit: widget.fit,
      placeholder: (_, __) => const MangaPosterPlaceholder(icon: Icons.image_outlined),
      errorWidget: (_, __, ___) => Stack(
        fit: StackFit.expand,
        children: [
          const MangaPosterPlaceholder(icon: Icons.broken_image_outlined),
          Center(
            child: Tooltip(
              message: 'Retry poster image',
              child: Material(
                color: const Color(0xcc100c20),
                shape: const CircleBorder(),
                child: IconButton(
                  onPressed: () => setState(() => _retry++),
                  icon: const Icon(Icons.refresh_rounded),
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Colorful fail-safe artwork so missing catalog images never become blank or white.
class MangaPosterPlaceholder extends StatelessWidget {
  const MangaPosterPlaceholder({super.key, this.icon = Icons.auto_awesome_rounded});

  final IconData icon;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xff442075), Color(0xffb83e82), Color(0xff155a76)],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            const CustomPaint(painter: _PosterBurstPainter()),
            Align(
              alignment: const Alignment(0, .28),
              child: Icon(icon, size: 38, color: const Color(0xddfff3ca)),
            ),
            const Positioned(
              top: 9,
              right: 10,
              child: Icon(Icons.star_rounded, color: Color(0xffffe187), size: 18),
            ),
            const Positioned(
              left: 10,
              bottom: 12,
              child: Icon(Icons.bolt_rounded, color: Color(0xccffffff), size: 22),
            ),
          ],
        ),
      );
}

class _PosterBurstPainter extends CustomPainter {
  const _PosterBurstPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final origin = Offset(size.width * .5, size.height * .42);
    final paint = Paint()..color = const Color(0x29ffffff);
    for (var i = 0; i < 12; i++) {
      final angle = i * 3.14159 / 6;
      final outer = Offset(
        origin.dx + size.width * .9 * (i.isEven ? 1 : .58) * math.cos(angle),
        origin.dy + size.height * .9 * (i.isEven ? 1 : .58) * math.sin(angle),
      );
      final inner = Offset(origin.dx + size.width * .10 * math.cos(angle + .1), origin.dy + size.height * .10 * math.sin(angle + .1));
      canvas.drawLine(inner, outer, paint..strokeWidth = i.isEven ? 2 : 1);
    }
    final dots = Paint()..color = const Color(0x3affffff);
    for (double y = 8; y < size.height; y += 12) {
      for (double x = 8; x < size.width; x += 12) {
        if (((x ~/ 12) + (y ~/ 12)).isEven) canvas.drawCircle(Offset(x, y), 1, dots);
      }
    }
  }


  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Dark, colorful manga atmosphere that stays behind every route.
class MangaAtmosphere extends StatelessWidget {
  const MangaAtmosphere({super.key});

  @override
  Widget build(BuildContext context) => const RepaintBoundary(
        child: CustomPaint(painter: _MangaAtmospherePainter(), child: SizedBox.expand()),
      );
}

class _MangaAtmospherePainter extends CustomPainter {
  const _MangaAtmospherePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xff100c20), Color(0xff090b15), Color(0xff100b1b)],
        ).createShader(bounds),
    );

    void glow(Offset center, double radius, Color color) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(colors: [color.withValues(alpha: .20), color.withValues(alpha: 0)])
              .createShader(Rect.fromCircle(center: center, radius: radius)),
      );
    }

    glow(Offset(size.width * .93, size.height * .08), size.width * .60, const Color(0xff8b5cf6));
    glow(Offset(size.width * .04, size.height * .73), size.width * .55, const Color(0xffec4899));
    glow(Offset(size.width * .96, size.height * .86), size.width * .45, const Color(0xff06b6d4));

    // Subtle halftone dots and diagonal action strokes give a manga-print feel
    // without competing with readable page content.
    final dotPaint = Paint()..color = const Color(0x0fffffff);
    const spacing = 23.0;
    for (double y = 18; y < size.height; y += spacing) {
      for (double x = 18; x < size.width; x += spacing) {
        if (((x + y) ~/ spacing).isEven) canvas.drawCircle(Offset(x, y), 1.05, dotPaint);
      }
    }

    final stroke = Paint()
      ..color = const Color(0x0dffffff)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    final origin = Offset(size.width * .86, size.height * .15);
    for (var i = 0; i < 7; i++) {
      final offset = i * 17.0;
      canvas.drawLine(origin + Offset(-90 - offset, 0), origin + Offset(5, 180 + offset), stroke);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
