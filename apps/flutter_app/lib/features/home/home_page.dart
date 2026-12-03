import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/animeku_app.dart';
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
        Container(height: box.maxWidth > 780 ? 360 : 280, width: double.infinity, decoration: BoxDecoration(borderRadius: BorderRadius.circular(28), gradient: const LinearGradient(colors: [Color(0xff291657), Color(0xff10111d), Color(0xff131629)], begin: Alignment.topLeft, end: Alignment.bottomRight), border: Border.all(color: Colors.white.withValues(alpha: .08))), child: Stack(children: [Positioned(right: 0, top: 0, bottom: 0, width: box.maxWidth > 780 ? box.maxWidth * .44 : 170, child: const _HeroArt()), Positioned.fill(child: Padding(padding: const EdgeInsets.all(26), child: Align(alignment: Alignment.centerLeft, child: SizedBox(width: box.maxWidth > 780 ? 430 : box.maxWidth * .65, child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), decoration: BoxDecoration(color: const Color(0xff8b5cf6).withValues(alpha: .2), borderRadius: BorderRadius.circular(20)), child: const Text('YOUR ANIME UNIVERSE', style: TextStyle(color: Color(0xffc4b5fd), letterSpacing: 1.2, fontSize: 10, fontWeight: FontWeight.bold))), const SizedBox(height: 14), Text('Stories that\nstay with you.', style: TextStyle(fontSize: box.maxWidth > 700 ? 36 : 29, height: 1.12, fontWeight: FontWeight.w800)), const SizedBox(height: 10), const Text('Find your next favorite, one episode at a time.', style: TextStyle(color: Color(0xffb4b4c3), fontSize: 13)), const SizedBox(height: 20), FilledButton.icon(onPressed: () => context.push('/catalog/popular'), icon: const Icon(Icons.play_arrow_rounded), label: const Text('Explore anime'), style: FilledButton.styleFrom(backgroundColor: const Color(0xff8b5cf6), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13))) ])))))] )).animate().fadeIn(duration: 400.ms).slideY(begin: .04),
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
    return history.when(loading: () => const SizedBox.shrink(), error: (_, __) => const SizedBox.shrink(), data: (items) {
      final seen = <String>{};
      final resume = items.where((item) { final progress = (item['progress'] as num?)?.toDouble() ?? 0; final url = '${item['animeUrl'] ?? ''}'; return progress > 0 && progress < .97 && url.isNotEmpty && seen.add(url); }).take(12).toList();
      if (resume.isEmpty) return const SizedBox.shrink();
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Continue watching', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)), const SizedBox(height: 10), SizedBox(height: 245, child: ListView.separated(scrollDirection: Axis.horizontal, itemCount: resume.length, separatorBuilder: (_, __) => const SizedBox(width: 14), itemBuilder: (context, index) { final item = resume[index]; return _ContinueTile(item: item); }))]);
    });
  }
}

class _RecommendationShelf extends ConsumerWidget {
  const _RecommendationShelf();
  @override Widget build(BuildContext context, WidgetRef ref) => ref.watch(personalizedProvider).when(loading: () => const SizedBox.shrink(), error: (_, __) => const SizedBox.shrink(), data: (items) => items.isEmpty ? const SizedBox.shrink() : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Picked for you', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)), const SizedBox(height: 10), SizedBox(height: 244, child: ListView.separated(scrollDirection: Axis.horizontal, itemCount: items.length.clamp(0, 12).toInt(), separatorBuilder: (_, __) => const SizedBox(width: 14), itemBuilder: (_, index) => SizedBox(width: 137, child: AnimeTile(anime: Anime.fromJson(items[index])))))]));
}

class _ContinueTile extends StatelessWidget {
  const _ContinueTile({required this.item}); final Map<String, dynamic> item;
  @override Widget build(BuildContext context) {
    final progress = ((item['progress'] as num?)?.toDouble() ?? 0).clamp(0.0, 1.0).toDouble();
    final image = '${item['image'] ?? ''}';
    return SizedBox(width: 142, child: InkWell(onTap: () { final uri = Uri(path: '/player', queryParameters: {'url': '${item['episodeUrl'] ?? ''}', 'anime': '${item['animeUrl'] ?? ''}', 'title': '${item['animeTitle'] ?? item['title'] ?? ''}', 'image': image, 'episode': '${item['episodeTitle'] ?? ''}'}); context.push(uri.toString()); }, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(15), child: image.isEmpty ? const _PosterPlaceholder() : CachedNetworkImage(imageUrl: image, width: 142, fit: BoxFit.cover, errorWidget: (_, __, ___) => const _PosterPlaceholder()))), const SizedBox(height: 8), Text('${item['animeTitle'] ?? 'Anime'}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)), Text('${item['episodeTitle'] ?? 'Continue episode'}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white54, fontSize: 10)), const SizedBox(height: 4), ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: progress, minHeight: 4, color: const Color(0xffa855f7), backgroundColor: const Color(0xff272532)))])));
  }
}

class AnimeTile extends StatelessWidget {
  const AnimeTile({super.key, required this.anime}); final Anime anime;
  @override Widget build(BuildContext context) => InkWell(onTap: anime.url.isEmpty ? null : () => context.push('/anime?url=${Uri.encodeComponent(anime.url)}'), borderRadius: BorderRadius.circular(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(15), child: Stack(fit: StackFit.expand, children: [if (anime.image.isNotEmpty) CachedNetworkImage(imageUrl: anime.image, fit: BoxFit.cover, placeholder: (_, __) => const _PosterPlaceholder(), errorWidget: (_, __, ___) => const _PosterPlaceholder()) else const _PosterPlaceholder(), Align(alignment: Alignment.bottomCenter, child: Container(height: 75, decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Color(0xdd080910)])))), if (anime.rating.isNotEmpty) Positioned(left: 8, top: 8, child: Container(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4), decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(8)), child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.star_rounded, color: Color(0xffffcc66), size: 13), const SizedBox(width: 3), Text(anime.rating, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold))])))]))), const SizedBox(height: 9), Text(anime.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, height: 1.25)), if (anime.latestEpisode.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(anime.latestEpisode, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xffaaa8bb), fontSize: 10))) ]));
}

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.child, this.selected = 0}); final Widget child; final int selected;
  @override Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) { final wide = constraints.maxWidth >= 900; return Scaffold(body: SafeArea(child: Row(children: [if (wide) NavigationRail(backgroundColor: const Color(0xff0c0d15), selectedIndex: selected, onDestinationSelected: (index) => _navigate(context, index), labelType: NavigationRailLabelType.all, destinations: const [NavigationRailDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: Text('Home')), NavigationRailDestination(icon: Icon(Icons.search), label: Text('Search')), NavigationRailDestination(icon: Icon(Icons.forum_outlined), label: Text('Community')), NavigationRailDestination(icon: Icon(Icons.bookmark_border), label: Text('My list'))]), Expanded(child: child)])), bottomNavigationBar: wide ? null : NavigationBar(selectedIndex: selected, onDestinationSelected: (index) => _navigate(context, index), destinations: const [NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'Home'), NavigationDestination(icon: Icon(Icons.search_rounded), label: 'Search'), NavigationDestination(icon: Icon(Icons.forum_outlined), label: 'Community'), NavigationDestination(icon: Icon(Icons.bookmark_border), label: 'My list')])); });
  void _navigate(BuildContext context, int index) { if (index == 0) context.go('/'); if (index == 1) context.go('/search'); if (index == 2) context.go('/community'); if (index == 3) context.go('/favorites'); }
}

class _BrandMark extends StatelessWidget { const _BrandMark(); @override Widget build(BuildContext context) => Container(width: 38, height: 38, decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), gradient: const LinearGradient(colors: [Color(0xffa855f7), Color(0xff4f46e5)])), child: const Icon(Icons.bolt_rounded, color: Colors.white)); }
class _HeroArt extends StatelessWidget { const _HeroArt(); @override Widget build(BuildContext context) => Container(decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.centerLeft, end: Alignment.centerRight, colors: [Color(0x0010111d), Color(0x660b0b14), Color(0xff141225)])), child: const Center(child: Icon(Icons.auto_awesome, size: 108, color: Color(0x559d7cff)))); }
class _PosterPlaceholder extends StatelessWidget { const _PosterPlaceholder(); @override Widget build(BuildContext context) => Container(color: const Color(0xff181824), child: const Center(child: Icon(Icons.movie_outlined, color: Color(0xff77758c), size: 30))); }
class _LoadingRow extends StatelessWidget { const _LoadingRow(); @override Widget build(BuildContext context) => const Center(child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xffa78bfa))); }
class _ShelfError extends StatelessWidget { const _ShelfError({required this.message}); final String message; @override Widget build(BuildContext context) => Center(child: Text('Could not load anime. Check API configuration and try again.\n${message.length > 90 ? message.substring(0, 90) : message}', style: const TextStyle(color: Color(0xffaaa8bb), fontSize: 12))); }
