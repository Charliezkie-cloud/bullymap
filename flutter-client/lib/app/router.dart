import 'package:bullymap/core/config/env.dart';
import 'package:bullymap/features/auth/data/repositories/auth_repository.dart';
import 'package:bullymap/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:bullymap/features/auth/presentation/screens/sign_up_screen.dart';
import 'package:bullymap/features/error/presentation/screens/no_mapbox_token_screen.dart';
import 'package:bullymap/features/error/presentation/screens/not_found_screen.dart';
import 'package:bullymap/features/profile/presentation/screens/profile_screen.dart';
import 'package:bullymap/features/settings/presentation/screens/settings_screen.dart';
import 'package:bullymap/features/intro/presentation/screens/intro_screen.dart';
import 'package:bullymap/features/home/presentation/screens/home_screen.dart';
import 'package:bullymap/app/routes.dart';
import 'package:bullymap/widgets/main_navigation_scaffold.dart';
import 'package:go_router/go_router.dart';

final bool _hasMapboxToken =
    Env.mapBoxAccessToken.isNotEmpty && Env.mapBoxAccessToken.startsWith('pk');

final GoRouter appRouter = GoRouter(
  initialLocation: _hasMapboxToken ? Routes.intro : NoMapboxTokenScreen.routeName,
  routes: _hasMapboxToken
      ? [
          StatefulShellRoute.indexedStack(
            builder: (context, state, navigationShell) => MainNavigationScaffold(navigationShell: navigationShell),
            branches: [
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: Routes.home,
                    name: 'home',
                    builder: (context, state) => const HomeScreen(title: "Home")
                  ),
                ]
              ),

              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: Routes.profile,
                    name: 'profile',
                    builder: (context, state) => const ProfileScreen(title: "Profile")
                  ),
                ]
              ),

              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: Routes.settings,
                    name: 'settings',
                    builder: (context, state) => const SettingsScreen(title: "Settings")
                  ),
                ]
              ),
            ]
          ),

          GoRoute(
            path: Routes.intro,
            name: 'intro',
            builder: (context, state) => const IntroScreen(title: "Intro")
          ),

          GoRoute(
            path: Routes.signIn,
            name: 'signIn',
            builder: (context, state) => SignInScreen(
              onSignIn: AuthRepository.instance.signIn,
            ),
          ),

          GoRoute(
            path: Routes.signUp,
            name: 'signUp',
            builder: (context, state) => SignUpScreen(
              onSignUp: AuthRepository.instance.signUp,
            ),
          ),
        ]
      : [
          GoRoute(
            path: NoMapboxTokenScreen.routeName,
            name: 'noMapboxToken',
            builder: (context, state) => const NoMapboxTokenScreen(),
          ),
        ],
  errorBuilder: (context, state) => _hasMapboxToken
      ? NotFoundScreen(error: state.error)
      : const NoMapboxTokenScreen(),
);