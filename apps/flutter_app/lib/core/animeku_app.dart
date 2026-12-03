import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../features/anime/anime_pages.dart';
import '../features/anime/schedule_page.dart';
import '../features/home/home_page.dart';
import '../features/search/search_page.dart';
import '../features/auth/auth_page.dart';
import '../features/community/community_page.dart';
import '../services/anime_api.dart';
import '../services/auth_service.dart';
import '../services/member_api.dart';
import '../features/profile/library_page.dart';
import '../features/home/splash_page.dart';

final animeApiProvider = Provider<AnimeApi>((ref) => AnimeApi());
final authServiceProvider = Provider<AuthService>((ref) => AuthService());
final memberApiProvider = Provider<MemberApi>((ref) => MemberApi(ref.watch(authServiceProvider)));
final routerProvider = Provider<GoRouter>((ref) => GoRouter(initialLocation: '/splash', routes: [
  GoRoute(path: '/splash', builder: (context, state) => const SplashPage()),
  GoRoute(path: '/',  builder: (context, state) => const HomePage()),
  GoRoute(path: '/search', builder: (context, state) => const SearchPage()),
  GoRoute(path: '/login', builder: (context, state) => const AuthPage()),
  GoRoute(path: '/community', builder: (context, state) => const CommunityPage()),
  GoRoute(path: '/favorites', builder: (context, state) => const LibraryPage(favorites: true)),
  GoRoute(path: '/history', builder: (context, state) => const LibraryPage(favorites: false)),
  GoRoute(path: '/catalog/:kind', builder: (context, state) => CatalogPage(kind: state.pathParameters['kind']!)),
  GoRoute(path: '/schedule', builder: (context, state) => const SchedulePage()),
  GoRoute(path: '/anime', builder: (context, state) => AnimeDetailsPage(url: state.uri.queryParameters['url'] ?? '')),
  GoRoute(path: '/player', builder: (context, state) => PlayerPage(url: state.uri.queryParameters['url'] ?? '')),
]));

class AnimekuApp extends ConsumerWidget {
  const AnimekuApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = ColorScheme.fromSeed(seedColor: const Color(0xffa855f7), brightness: Brightness.dark, surface: const Color(0xff10111a));
    return MaterialApp.router(title: 'Animeku', debugShowCheckedModeBanner: false, theme: ThemeData(colorScheme: scheme, scaffoldBackgroundColor: const Color(0xff080910), textTheme: GoogleFonts.manropeTextTheme(ThemeData.dark().textTheme), useMaterial3: true, cardTheme: CardThemeData(color: const Color(0xff11121c), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))), appBarTheme: const AppBarTheme(backgroundColor: Colors.transparent, surfaceTintColor: Colors.transparent)), routerConfig: ref.watch(routerProvider));
  }
}
