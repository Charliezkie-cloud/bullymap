import 'package:bullymap/widgets/main_navigation_scaffold.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

int _homeBuilds = 0;
int _homeDisposals = 0;

class _HomeStub extends StatefulWidget {
  const _HomeStub();

  @override
  State<_HomeStub> createState() => _HomeStubState();
}

class _HomeStubState extends State<_HomeStub> {
  @override
  void initState() {
    super.initState();
    _homeBuilds++;
  }

  @override
  void dispose() {
    _homeDisposals++;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const Scaffold(body: Text('home-map'));
}

class _ProfileStub extends StatelessWidget {
  const _ProfileStub();

  @override
  Widget build(BuildContext context) => const Scaffold(body: Text('profile'));
}

class _IntroStub extends StatelessWidget {
  const _IntroStub();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Builder(
        builder: (context) => TextButton(
          onPressed: () => context.push('/'),
          child: const Text('next'),
        ),
      ),
    );
  }
}

GoRouter _buildRouter() {
  return GoRouter(
    initialLocation: '/intro',
    routes: [
      GoRoute(path: '/intro', builder: (context, state) => const _IntroStub()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            MainNavigationScaffold(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => const _HomeStub(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const _ProfileStub(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

void main() {
  setUp(() {
    _homeBuilds = 0;
    _homeDisposals = 0;
  });

  // The intro pushes the shell, so the home branch page is an imperative match.
  // Re-tapping the active tab used to go to the branch's initial location,
  // which swapped that page for a new one and recreated the map.
  testWidgets('re-tapping the active tab keeps the home screen alive', (
    tester,
  ) async {
    final router = _buildRouter();
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    await tester.tap(find.text('next'));
    await tester.pumpAndSettle();
    expect(_homeBuilds, 1);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();

    expect(_homeBuilds, 1);
    expect(_homeDisposals, 0);
    expect(find.text('home-map'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('profile'), findsOneWidget);
    expect(_homeDisposals, 0);
  });
}
