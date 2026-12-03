import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/animeku_app.dart';
import '../../core/liquid_glass.dart';
import '../../models/anime.dart';

final continueWatchingProvider = FutureProvider<List<Map<String, dynamic>>>((ref) => ref.watch(memberApiProvider).history());
final personalizedProvider = FutureProvider<List<Map<String, dynamic>>>((ref) => ref.watch(memberApiProvider).recommendations());

class HomePage extends ConsumerWidget {
  const HomePage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppShell(selected: 0, child: RefreshIndicator(onRefresh: () async { ref.invalidate(animeApiProvider); ref.invalidate(continueWatchingProvider); ref.invalidate(personalizedProvider); }, child: CustomScrollView(slivers: [
      SliverPadding(padding: const EdgeInsets.fromLTRB(22, 20, 22, 28), sliver: SliverToBoxAdapter(child: LayoutBuilder(builder: (context, box) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [const _BrandMark(), const SizedBox(width: 12), const Expanded(child: Text('ANIMEKU', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, letterSpacing: 3))), IconButton(onPressed: () => context.push('/schedule'), icon: const Icon(Icons.calendar_month_rounded, size: 23)), IconButton(onPressed: () => context.push('/search'), icon: const Icon(Icons.search_rounded, size: 27)), InkWell(onTap: () => context.push('/profile'), borderRadius: BorderRadius.circular(22), child: const CircleAvatar(radius: 19, backgroundColor: Color(0xff242337), child: Icon(Icons.person_outline, color: Color(0xffc4b5fd)))) ]),
        const SizedBox(height: 25),
        LiquidGlass(borderRadius: 28, tint: const Color(0xd8151123), child: SizedBox(height: box.maxWidth > 780 ? 360 : 280, width: double.infinity, child: Stack(children: [Positioned(right: 0, top: 0, bottom: 0, width: box.maxWidth > 780 ? box.maxWidth * .44 : 170, child: const _HeroArt()), Positioned.fill(child: Padding(padding: const EdgeInsets.all(26), child: Align(alignment: Alignment.centerLeft, child: SizedBox(width: box.maxWidth > 780 ? 430 : box.maxWidth * .65, child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), decoration: BoxDecoration(color: const Color(0xff8b5cf6).withValues(alpha: .2), borderRadius: BorderRadius.circular(20)), child: const Text('YOUR ANIME UNIVERSE', style: TextStyle(color: Color(0xffc4b5fd), letterSpacing: 1.2, fontSize: 10, fontWeight: FontWeight.bold))), const SizedBox(height: 14), Text('Stories that\nstay with you.', style: TextStyle(fontSize: box.maxWidth > 700 ? 36 : 29, height: 1.12, fontWeight: FontWeight.w800)), const SizedBox(height: 10), const Text('Find your next favorite, one episode at a time.', style: TextStyle(color: Color(0xffb4b4c3), fontSize: 13)), const SizedBox(height: 20), FilledButton.icon(onPressed: () => context.push('/catalog/popular'), icon: const Icon(Icons.play_arrow_rounded), label: const Text('Explore anime'), style: FilledButton.styleFrom(backgroundColor: const Color(0xff8b5cf6), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13))) ])))))] ))).animate().fadeIn(duration: 400.ms).slideY(begin: .04),
        const SizedBox(height: 28),
        Row(children: [const Expanded(child: Text('Discover', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800))), TextButton.icon(onPressed: () => context.push('/search'), icon: const Icon(Icons.tune_rounded, size: 17), label: const Text('Search'))]),
        const SizedBox(height: 8),
        _AnimeShelf(title: 'Popular right now', category: 'popular'),
        const SizedBox(height: 28), const _RecommendationShelf(),
        const SizedBox(height: 28), const _ContinueShelf(),
        const SizedBox(height: 28), _AnimeShelf(title: 'Ongoing', category: 'ongoing'),
        const SizedBox(height: 28), _AnimeShelf(title: 'Completed', category: 'completed'),
        const SizedBox(height: 20),
      ]))))
    ])));
  }
}

class _AnimeShelf extends ConsumerWidget {
  const _AnimeShelf({required this.title, required this.category});
  final String title, category;
  @override Widget build(BuildContext context, WidgetRef ref) {
    final future = ref.watch(animeApiProvider).browse(category);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(children: [Expanded(child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))), TextButton(onPressed: () => context.push('/catalog/$category'), child: const Text('See all  →'))]), const SizedBox(height: 8), SizedBox(height: 244, child: FutureBuilder<List<Anime>>(future: future, builder: (context, snapshot) { if (snapshot.connectionState == ConnectionState.waiting) return const _LoadingRow(); if (snapshot.hasError) return _ShelfError(message: snapshot.error.toString()); final items = snapshot.data ?? []; if (items.isEmpty) return const Center(child: Text('No anime available right now', style: TextStyle(color: Colors.white54))); return ListView.separated(scrollDirection: Axis.horizontal, itemCount: items.length.clamp(0, 12).toInt(), separatorBuilder: (_, __) => const SizedBox(width: 14), itemBuilder: (context, index) => SizedBox(width: 137, child: AnimeTile(anime: items[index]))); }))]);
  }
}

class _ContinueShelf extends ConsumerWidget {
  const _ContinueShelf();
  @override Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(continueWatchingProvider);
    return history.when(loading: () => const SizedBox.shrink(), error: (_, __) => Padding(padding: const EdgeInsets.symmetric(vertical: 14), child: Row(children: [const Expanded(child: Text('Sign in or check the backend connection to sync your watch history.', style: TextStyle(color: Color(0xffc3b9d3)))), TextButton(onPressed: () => context.push('/login'), child: const Text('Sign in'))])), data: (items) {
      final seen = <String>{};
      final resume = items.where((item) { final progress = (item['progress'] as num?)?.toDouble() ?? 0; final url = '${item['animeUrl'] ?? ''}'; return progress > 0 && progress < .97 && url.isNotEmpty && seen.add(url); }).take(12).toList();
      if (resume.isEmpty) return const SizedBox.shrink();
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Continue watching', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)), const SizedBox(height: 10), SizedBox(height: 245, child: ListView.separated(scrollDirection: Axis.horizontal, itemCount: resume.length, separatorBuilder: (_, __) => const SizedBox(width: 14), itemBuilder: (context, index) { final item = resume[index]; return _ContinueTile(item: item); }))]);
    });
  }
}

class _RecommendationShelf extends ConsumerWidget {
  const _RecommendationShelf();
  @override Widget build(BuildContext context, WidgetRef ref) => ref.watch(personalizedProvider).when(loading: () => const SizedBox.shrink(), error: (_, __) => Padding(padding: const EdgeInsets.symmetric(vertical: 14), child: Row(children: [const Expanded(child: Text('Sign in or check the backend connection for tailored anime picks.', style: TextStyle(color: Color(0xffc3b9d3)))), TextButton(onPressed: () => context.push('/login'), child: const Text('Sign in'))])), data: (items) => items.isEmpty ? const SizedBox.shrink() : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Picked for you', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)), const SizedBox(height: 10), SizedBox(height: 244, child: ListView.separated(scrollDirection: Axis.horizontal, itemCount: items.length.clamp(0, 12).toInt(), separatorBuilder: (_, __) => const SizedBox(width: 14), itemBuilder: (_, index) => SizedBox(width: 137, child: AnimeTile(anime: Anime.fromJson(items[index])))))]));
}

class _ContinueTile extends StatelessWidget {
  const _ContinueTile({required this.item}); final Map<String, dynamic> item;
  @override Widget build(BuildContext context) {
    final progress = ((item['progress'] as num?)?.toDouble() ?? 0).clamp(0.0, 1.0).toDouble();
    final image = '${item['image'] ?? ''}';
    return SizedBox(width: 142, child: InkWell(onTap: () { final uri = Uri(path: '/player', queryParameters: {'url': '${item['episodeUrl'] ?? ''}', 'anime': '${item['animeUrl'] ?? ''}', 'title': '${item['animeTitle'] ?? item['title'] ?? ''}', 'image': image, 'episode': '${item['episodeTitle'] ?? ''}'}); context.push(uri.toString()); }, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(15), child: AnimePoster(imageUrl: image, fit: BoxFit.cover))), const SizedBox(height: 8), Text('${item['animeTitle'] ?? 'Anime'}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)), Text('${item['episodeTitle'] ?? 'Continue episode'}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white54, fontSize: 10)), const SizedBox(height: 4), ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: progress, minHeight: 4, color: const Color(0xffa855f7), backgroundColor: const Color(0xff272532)))])));
  }
}

class AnimeTile extends StatelessWidget {
  const AnimeTile({super.key, required this.anime}); final Anime anime;
  @override Widget build(BuildContext context) => InkWell(onTap: anime.url.isEmpty ? null : () => context.push('/anime?url=${Uri.encodeComponent(anime.url)}'), borderRadius: BorderRadius.circular(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(15), child: Stack(fit: StackFit.expand, children: [AnimePoster(imageUrl: anime.image), Align(alignment: Alignment.bottomCenter, child: Container(height: 75, decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Color(0xdd080910)])))), if (anime.rating.isNotEmpty) Positioned(left: 8, top: 8, child: Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4), decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(8)), child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.star_rounded, color: Color(0xffffcc66), size: 13), const SizedBox(width: 3), Text(anime.rating, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold))])))]))), const SizedBox(height: 9), Text(anime.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, height: 1.25)), if (anime.latestEpisode.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(anime.latestEpisode, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xffaaa8bb), fontSize: 10))) ]));
}

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.child, this.selected = 0});
  final Widget child;
  final int selected;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 900;
          final destinations = const [
            NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'Home'),
            NavigationDestination(icon: Icon(Icons.search_rounded), label: 'Search'),
            NavigationDestination(icon: Icon(Icons.forum_outlined), label: 'Community'),
            NavigationDestination(icon: Icon(Icons.bookmark_border), label: 'My list'),
          ];
          return Scaffold(
            extendBody: true,
            backgroundColor: Colors.transparent,
            body: SafeArea(
              child: Row(
                children: [
                  if (wide)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
                      child: LiquidGlass(
                        borderRadius: 22,
                        child: NavigationRail(
                          backgroundColor: Colors.transparent,
                          selectedIndex: selected,
                          onDestinationSelected: (index) => _navigate(context, index),
                          labelType: NavigationRailLabelType.all,
                          destinations: const [
                            NavigationRailDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: Text('Home')),
                            NavigationRailDestination(icon: Icon(Icons.search), label: Text('Search')),
                            NavigationRailDestination(icon: Icon(Icons.forum_outlined), label: Text('Community')),
                            NavigationRailDestination(icon: Icon(Icons.bookmark_border), label: Text('My list')),
                          ],
                        ),
                      ),
                    ),
                  Expanded(child: child),
                ],
              ),
            ),
            bottomNavigationBar: wide
                ? null
                : Padding(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                    child: LiquidGlass(
                      borderRadius: 24,
                      tint: const Color(0xe6151123),
                      child: NavigationBar(
                        height: 68,
                        backgroundColor: Colors.transparent,
                        selectedIndex: selected,
                        onDestinationSelected: (index) => _navigate(context, index),
                        destinations: destinations,
                      ),
                    ),
                  ),
          );
        },
      );

  void _navigate(BuildContext context, int index) {
    if (index == 0) context.go('/');
    if (index == 1) context.go('/search');
    if (index == 2) context.go('/community');
    if (index == 3) context.go('/favorites');
  }
}

class _BrandMark extends StatelessWidget { const _BrandMark(); @override Widget build(BuildContext context) => ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.asset('assets/branding/animeku-icon.png', width: 38, height: 38, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(width: 38, height: 38, decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xffa855f7), Color(0xff4f46e5)])), child: const Icon(Icons.bolt_rounded, color: Colors.white)))); }
class _HeroArt extends StatelessWidget {
  const _HeroArt();

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: const _MangaHeroPainter(),
        child: const SizedBox.expand(),
      );
}

class _MangaHeroPainter extends CustomPainter {
  const _MangaHeroPainter();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas.save();
    canvas.scale(size.width / 300, size.height / 300);

    // High-energy color burst, halftone dots and bold ink contours make the
    // empty hero artwork feel like a colored manga panel rather than a blank card.
    final burst = Path()..moveTo(186, 150);
    for (var i = 0; i < 18; i++) {
      final angle = i * math.pi / 9;
      final radius = i.isEven ? 190.0 : 142.0;
      burst.lineTo(186 + math.cos(angle) * radius, 150 + math.sin(angle) * radius);
    }
    burst.close();
    canvas.drawPath(
      burst,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xfff472b6), Color(0xff8b5cf6), Color(0xff22d3ee)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(const Rect.fromLTWH(0, 0, 300, 300)),
    );

    final dots = Paint()..color = const Color(0x44ffffff);
    for (var y = 16.0; y < 290; y += 13) {
      for (var x = 15.0; x < 290; x += 13) {
        if (((x / 13).floor() + (y / 13).floor()) % 2 == 0) {
          canvas.drawCircle(Offset(x, y), 1.15, dots);
        }
      }
    }

    final ink = Paint()..color = const Color(0xff171024);
    final face = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xffffdfc2), Color(0xffffa7c7)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(const Rect.fromLTWH(110, 90, 150, 190));
    final hair = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xff21143c), Color(0xff5231a2), Color(0xff171024)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(const Rect.fromLTWH(90, 35, 170, 150));

    // Hair silhouette, face and jacket: abstract original manga character art.
    final hairShape = Path()
      ..moveTo(92, 157)
      ..quadraticBezierTo(65, 93, 119, 54)
      ..lineTo(109, 26)
      ..lineTo(151, 42)
      ..lineTo(178, 20)
      ..lineTo(194, 47)
      ..quadraticBezierTo(257, 61, 258, 135)
      ..lineTo(235, 185)
      ..lineTo(103, 194)
      ..close();
    canvas.drawPath(hairShape, hair);

    final facePath = Path()
      ..moveTo(119, 103)
      ..quadraticBezierTo(113, 83, 137, 76)
      ..quadraticBezierTo(202, 59, 228, 104)
      ..lineTo(220, 191)
      ..quadraticBezierTo(204, 231, 171, 236)
      ..quadraticBezierTo(132, 223, 124, 185)
      ..close();
    canvas.drawPath(facePath, face);

    final bang = Path()
      ..moveTo(99, 126)
      ..lineTo(108, 62)
      ..lineTo(151, 47)
      ..lineTo(149, 110)
      ..lineTo(178, 59)
      ..lineTo(182, 119)
      ..lineTo(217, 76)
      ..lineTo(234, 132)
      ..lineTo(214, 116)
      ..lineTo(203, 145)
      ..lineTo(180, 119)
      ..lineTo(156, 146)
      ..lineTo(132, 119)
      ..close();
    canvas.drawPath(bang, hair);

    final eyeWhite = Paint()..color = Colors.white;
    final iris = Paint()..color = const Color(0xff06b6d4);
    final outline = Paint()
      ..color = const Color(0xff171024)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    for (final x in [150.0, 194.0]) {
      canvas.drawOval(Rect.fromCenter(center: Offset(x, 157), width: 27, height: 12), eyeWhite);
      canvas.drawCircle(Offset(x + 1, 157), 5.2, iris);
      canvas.drawCircle(Offset(x + 1, 157), 2.2, ink);
      canvas.drawLine(Offset(x - 13, 147), Offset(x + 11, 144), outline);
    }
    canvas.drawLine(const Offset(167, 181), const Offset(177, 184), outline);

    final jacket = Path()
      ..moveTo(124, 219)
      ..lineTo(97, 245)
      ..lineTo(76, 300)
      ..lineTo(267, 300)
      ..lineTo(238, 245)
      ..lineTo(215, 219)
      ..lineTo(180, 252)
      ..close();
    canvas.drawPath(jacket, Paint()..color = const Color(0xff252046));
    final collar = Path()
      ..moveTo(137, 224)
      ..lineTo(180, 253)
      ..lineTo(160, 282)
      ..lineTo(126, 235)
      ..close();
    canvas.drawPath(collar, Paint()..color = const Color(0xfff472b6));
    canvas.drawPath(
      Path()
        ..moveTo(217, 222)
        ..lineTo(180, 253)
        ..lineTo(200, 282)
        ..lineTo(232, 235)
        ..close(),
      Paint()..color = const Color(0xffa78bfa),
    );

    final glint = Paint()
      ..color = const Color(0xffffe187)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(48, 90), const Offset(67, 67), glint);
    canvas.drawLine(const Offset(54, 100), const Offset(79, 96), glint);
    canvas.drawLine(const Offset(251, 61), const Offset(270, 42), glint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PosterPlaceholder extends StatelessWidget { const _PosterPlaceholder(); @override Widget build(BuildContext context) => const MangaPosterPlaceholder(icon: Icons.movie_outlined); }
class _LoadingRow extends StatelessWidget { const _LoadingRow(); @override Widget build(BuildContext context) => const Center(child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xffa78bfa))); }
class _ShelfError extends StatelessWidget { const _ShelfError({required this.message}); final String message; @override Widget build(BuildContext context) => Center(child: Text('Could not load anime. Check API configuration and try again.\n${message.length > 90 ? message.substring(0, 90) : message}', style: const TextStyle(color: Color(0xffaaa8bb), fontSize: 12))); }
