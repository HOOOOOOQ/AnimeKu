import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../features/anime/anime_pages.dart';
import '../features/anime/schedule_page.dart';
import '../features/player/player_page.dart';
import '../features/home/home_page.dart';
import '../features/search/search_page.dart';
import '../features/auth/auth_page.dart';
import '../features/community/community_page.dart';
import '../features/community/blocked_users_page.dart';
import '../services/anime_api.dart';
import '../services/auth_service.dart';
import '../services/member_api.dart';
import '../services/comments_api.dart';
import '../features/profile/library_page.dart';
import '../features/home/splash_page.dart';
import '../features/home/onboarding_page.dart';
import '../features/profile/profile_page.dart';
import '../features/profile/notifications_page.dart';
import '../features/admin/admin_page.dart';
import 'liquid_glass.dart';

final animeApiProvider = Provider<AnimeApi>((ref) => AnimeApi());
final authServiceProvider = Provider<AuthService>((ref) => AuthService());
final memberApiProvider = Provider<MemberApi>((ref) => MemberApi(ref.watch(authServiceProvider)));
final commentsApiProvider = Provider<CommentsApi>((ref) => CommentsApi(ref.watch(authServiceProvider)));
final routerProvider = Provider<GoRouter>((ref) => GoRouter(initialLocation: '/splash', routes: [
  GoRoute(path: '/splash', builder: (context, state) => const SplashPage()),
  GoRoute(path: '/onboarding', builder: (context, state) => const OnboardingPage()),
  GoRoute(path: '/',  builder: (context, state) => const HomePage()),
  GoRoute(path: '/search', builder: (context, state) => const SearchPage()),
  GoRoute(path: '/login', builder: (context, state) => const AuthPage()),
  GoRoute(path: '/community', builder: (context, state) => const CommunityPage()),
  GoRoute(path: '/blocks', builder: (context, state) => const BlockedUsersPage()),
  GoRoute(path: '/favorites', builder: (context, state) => const LibraryPage(favorites: true)),
  GoRoute(path: '/history', builder: (context, state) => const LibraryPage(favorites: false)),
  GoRoute(path: '/profile', builder: (context, state) => const ProfilePage()),
  GoRoute(path: '/notifications', builder: (context, state) => const NotificationsPage()),
  GoRoute(path: '/admin', builder: (context, state) => const AdminPage()),
  GoRoute(path: '/profile/edit', builder: (context, state) => ProfileEditPage(user: state.extra is Map ? Map<String, dynamic>.from(state.extra as Map) : const {})),
  GoRoute(path: '/catalog/:kind', builder: (context, state) => CatalogPage(kind: state.pathParameters['kind']!)),
  GoRoute(path: '/schedule', builder: (context, state) => const SchedulePage()),
  GoRoute(path: '/anime', builder: (context, state) => AnimeDetailsPage(url: state.uri.queryParameters['url'] ?? '')),
  GoRoute(path: '/player', builder: (context, state) => PlayerPage(url: state.uri.queryParameters['url'] ?? '', animeUrl: state.uri.queryParameters['anime'] ?? '', animeTitle: state.uri.queryParameters['title'] ?? '', image: state.uri.queryParameters['image'] ?? '', episodeTitle: state.uri.queryParameters['episode'] ?? '')),
]));

class AnimekuApp extends ConsumerWidget {
  const AnimekuApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const ink = Color(0xff0c0a16);
    const violet = Color(0xffa855f7);
    final scheme = ColorScheme.fromSeed(
      seedColor: violet,
      brightness: Brightness.dark,
      surface: const Color(0xff171326),
    ).copyWith(
      primary: const Color(0xffc084fc),
      secondary: const Color(0xffff6db6),
      tertiary: const Color(0xff50d9ed),
      surface: const Color(0xff171326),
      onSurface: const Color(0xfff8f4ff),
    );
    final baseTheme = ThemeData.dark(useMaterial3: true);
    final theme = baseTheme.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.transparent,
      canvasColor: ink,
      splashColor: violet.withValues(alpha: .12),
      highlightColor: Colors.white.withValues(alpha: .035),
      dividerColor: Colors.white.withValues(alpha: .09),
      cardTheme: CardThemeData(
        color: const Color(0xc9181426),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: Colors.white.withValues(alpha: .10)),
        ),
        margin: const EdgeInsets.symmetric(vertical: 6),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: Color(0xfff8f4ff),
        centerTitle: false,
        elevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: const Color(0xe6121020),
        indicatorColor: violet.withValues(alpha: .23),
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
              color: states.contains(WidgetState.selected)
                  ? const Color(0xffe7c9ff)
                  : const Color(0xffaaa4bb),
              fontWeight: states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
              fontSize: 11,
            )),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: Colors.transparent,
        indicatorColor: violet.withValues(alpha: .22),
        selectedIconTheme: const IconThemeData(color: Color(0xffe7c9ff)),
        unselectedIconTheme: const IconThemeData(color: Color(0xffaaa4bb)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0x99171326),
        labelStyle: const TextStyle(color: Color(0xffc3b9d3)),
        hintStyle: const TextStyle(color: Color(0xff888196)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: .13)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: .12)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xffc084fc), width: 1.5),
        ),
      ),
      chipTheme: baseTheme.chipTheme.copyWith(
        backgroundColor: const Color(0xc91d172c),
        side: BorderSide(color: Colors.white.withValues(alpha: .12)),
        labelStyle: const TextStyle(color: Color(0xffeadcff)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: const Color(0xff171326),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Color(0xf2121020),
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: Color(0xffe7c9ff),
        selectionColor: Color(0x668b5cf6),
        selectionHandleColor: Color(0xffc084fc),
      ),
    );
    return MaterialApp.router(
      title: 'Animeku',
      debugShowCheckedModeBanner: false,
      theme: theme,
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) => Stack(
        fit: StackFit.expand,
        children: [
          const MangaAtmosphere(),
          if (child != null) child,
        ],
      ),
    );
  }
}
