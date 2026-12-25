import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/signup_screen.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/content/presentation/screens/blog_screens.dart';
import '../../features/content/presentation/screens/pricing_screen.dart';
import '../../features/content/presentation/screens/projects_screen.dart';
import '../../features/content/presentation/screens/support_screen.dart';
import '../../features/engagement/presentation/screens/agent_leads_screen.dart';
import '../../features/engagement/presentation/screens/dashboard_screen.dart';
import '../../features/engagement/presentation/screens/seller_hub_screen.dart';
import '../../features/gruha_ai/presentation/screens/gruha_ai_screen.dart';
import '../../features/onboarding/presentation/screens/onboarding_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/profile/presentation/screens/settings_screen.dart';
import '../../features/properties/presentation/screens/favorites_screen.dart';
import '../../features/properties/presentation/screens/home_feed_screen.dart';
import '../../features/properties/presentation/screens/post_property_screen.dart';
import '../../features/properties/presentation/screens/property_comparison_screen.dart';
import '../../features/properties/presentation/screens/property_detail_screen.dart';
import '../../features/properties/presentation/screens/search_screen.dart';
import '../../shared/widgets/main_scaffold_nav.dart';
import '../../features/tools/presentation/tools_screen.dart';

CustomTransitionPage<T> _fadePage<T>({
  required Widget child,
  required GoRouterState state,
}) {
  return CustomTransitionPage<T>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 240),
    reverseTransitionDuration: const Duration(milliseconds: 190),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved =
          CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.02),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/splash',
    debugLogDiagnostics: false,
    routes: [
      GoRoute(
        path: '/splash',
        pageBuilder: (_, state) =>
            _fadePage(state: state, child: const SplashScreen()),
      ),
      GoRoute(
        path: '/onboarding',
        pageBuilder: (_, state) => _fadePage(
          state: state,
          child: OnboardingScreen(
            isReplay: state.uri.queryParameters['replay'] == '1',
          ),
        ),
      ),
      GoRoute(
        path: '/login',
        pageBuilder: (_, state) =>
            _fadePage(state: state, child: const LoginScreen()),
      ),
      GoRoute(
        path: '/signup',
        pageBuilder: (_, state) =>
            _fadePage(state: state, child: const SignupScreen()),
      ),
      GoRoute(
        path: '/properties/:id',
        pageBuilder: (_, state) => _fadePage(
          state: state,
          child: PropertyDetailScreen(propertyId: state.pathParameters['id'] ?? ''),
        ),
      ),
      GoRoute(
        path: '/compare',
        pageBuilder: (_, state) =>
            _fadePage(state: state, child: const PropertyComparisonScreen()),
      ),
      GoRoute(
        path: '/post-property',
        pageBuilder: (_, state) =>
            _fadePage(state: state, child: const PostPropertyScreen()),
      ),
      GoRoute(
        path: '/tools',
        pageBuilder: (_, state) =>
            _fadePage(state: state, child: const ToolsScreen()),
      ),
      GoRoute(
        path: '/gruha-ai',
        pageBuilder: (_, state) =>
            _fadePage(state: state, child: const GruhaAiScreen()),
      ),
      GoRoute(
        path: '/projects',
        pageBuilder: (_, state) =>
            _fadePage(state: state, child: const ProjectsScreen()),
      ),
      GoRoute(
        path: '/pricing',
        pageBuilder: (_, state) =>
            _fadePage(state: state, child: const PricingScreen()),
      ),
      GoRoute(
        path: '/blog',
        pageBuilder: (_, state) =>
            _fadePage(state: state, child: const BlogListScreen()),
      ),
      GoRoute(
        path: '/blog/:slug',
        pageBuilder: (_, state) => _fadePage(
          state: state,
          child: BlogDetailScreen(slug: state.pathParameters['slug'] ?? ''),
        ),
      ),
      GoRoute(
        path: '/dashboard',
        pageBuilder: (_, state) => _fadePage(
          state: state,
          child: DashboardScreen(
            initialTab: state.uri.queryParameters['tab'] ?? 'visits',
          ),
        ),
      ),
      GoRoute(
        path: '/seller',
        pageBuilder: (_, state) =>
            _fadePage(state: state, child: const SellerHubScreen()),
      ),
      GoRoute(
        path: '/agent',
        pageBuilder: (_, state) =>
            _fadePage(state: state, child: const AgentLeadsScreen()),
      ),
      GoRoute(
        path: '/support',
        pageBuilder: (_, state) => _fadePage(
          state: state,
          child: SupportScreen(
            initialTab: state.uri.queryParameters['tab'] ?? 'help',
          ),
        ),
      ),
      GoRoute(
        path: '/settings',
        pageBuilder: (_, state) =>
            _fadePage(state: state, child: const SettingsScreen()),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, __, navigationShell) =>
            MainScaffoldNav(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                pageBuilder: (_, state) =>
                    _fadePage(state: state, child: const HomeFeedScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/search',
                pageBuilder: (_, state) =>
                    _fadePage(state: state, child: const SearchScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/saved',
                pageBuilder: (_, state) =>
                    _fadePage(state: state, child: const FavoritesScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                pageBuilder: (_, state) =>
                    _fadePage(state: state, child: const ProfileScreen()),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
