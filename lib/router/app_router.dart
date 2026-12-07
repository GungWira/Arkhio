import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/auth_provider.dart';
import '../screens/book_detail_screen.dart';
import '../screens/book_form_screen.dart';
import '../screens/books_screen.dart';
import '../screens/home_screen.dart';
import '../screens/isbn_scanner_screen.dart';
import '../screens/loan_form_screen.dart';
import '../screens/loans_screen.dart';
import '../screens/login_screen.dart';
import '../screens/member_detail_screen.dart';
import '../screens/member_form_screen.dart';
import '../screens/members_screen.dart';
import '../screens/onboarding_screen.dart';
import '../screens/reports_screen.dart';
import '../widgets/arkhio_patterns.dart';
import '../widgets/glass_nav_bar.dart';
import '../widgets/mesh_background.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final authNotifier = ref.watch(authNotifierProvider);
  final rootNavigatorKey = GlobalKey<NavigatorState>();

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/splash',
    refreshListenable: authNotifier,
    redirect: (context, state) {
      final auth = authNotifier.state;
      final loc = state.matchedLocation;

      if (!auth.isInitialized) {
        return loc == '/splash' ? null : '/splash';
      }
      if (!auth.onboardingDone) {
        return loc == '/onboarding' ? null : '/onboarding';
      }
      if (!auth.isLoggedIn) {
        return loc == '/login' ? null : '/login';
      }
      if (loc == '/splash' || loc == '/onboarding' || loc == '/login') {
        return '/home';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (_, _) => const MeshBackground(
          child: Scaffold(
            backgroundColor: Colors.transparent,
            body: Center(
              child: ArkhioBrandMark(size: 64),
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (_, _) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (_, _) => const LoginScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MeshBackground(
            child: Scaffold(
              backgroundColor: Colors.transparent,
              extendBody: true,
              body: navigationShell,
              bottomNavigationBar: GlassNavBar(
                currentIndex: navigationShell.currentIndex,
                onTap: (index) => navigationShell.goBranch(
                  index,
                  initialLocation: index == navigationShell.currentIndex,
                ),
              ),
            ),
          );
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (_, _) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/books',
                builder: (_, _) => const BooksScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/loans',
                builder: (_, _) => const LoansScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/members',
                builder: (_, _) => const MembersScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: '/books/new',
        builder: (_, _) => const BookFormScreen(),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: '/books/:id',
        builder: (_, state) {
          final id = int.parse(state.pathParameters['id']!);
          return BookDetailScreen(bookId: id);
        },
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: '/books/:id/edit',
        builder: (_, state) {
          final id = int.parse(state.pathParameters['id']!);
          return BookFormScreen(bookId: id);
        },
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: '/loans/new',
        builder: (_, state) {
          final bookId = int.tryParse(state.uri.queryParameters['bookId'] ?? '');
          final memberId =
              int.tryParse(state.uri.queryParameters['memberId'] ?? '');
          return LoanFormScreen(
            preselectedBookId: bookId,
            preselectedMemberId: memberId,
          );
        },
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: '/members/new',
        builder: (_, _) => const MemberFormScreen(),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: '/members/:id',
        builder: (_, state) {
          final id = int.parse(state.pathParameters['id']!);
          return MemberDetailScreen(memberId: id);
        },
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: '/members/:id/edit',
        builder: (_, state) {
          final id = int.parse(state.pathParameters['id']!);
          return MemberFormScreen(memberId: id);
        },
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: '/scanner',
        builder: (_, _) => const IsbnScannerScreen(),
      ),
      GoRoute(
        parentNavigatorKey: rootNavigatorKey,
        path: '/reports',
        builder: (_, _) => const ReportsScreen(),
      ),
    ],
  );
});
