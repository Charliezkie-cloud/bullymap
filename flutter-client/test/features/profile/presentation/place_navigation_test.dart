import 'package:bullymap/core/services/place_pin_bridge.dart';
import 'package:bullymap/data/models/user_place.dart';
import 'package:bullymap/features/profile/presentation/place_navigation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

final _place = UserPlace(
  id: 'favorite-1',
  name: 'Mango Eatery',
  address: '123 Mango Avenue',
  latitude: 10.3157,
  longitude: 123.8854,
  mapboxId: 'poi.mango',
  timestamp: DateTime(2026, 12, 8),
);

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
  Widget build(BuildContext context) => const Scaffold(body: Text('home'));
}

class _ProfileStub extends StatelessWidget {
  const _ProfileStub();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: TextButton(
          onPressed: () => openPlaceOnMap(context, _place),
          child: const Text('open-place'),
        ),
      ),
    );
  }
}

void main() {
  setUp(() {
    _homeBuilds = 0;
    _homeDisposals = 0;
    PlacePinBridge.pending.value = null;
  });

  tearDown(() {
    PlacePinBridge.pending.value = null;
  });

  testWidgets('opening a place keeps the home branch alive after the intro', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/intro',
      routes: [
        GoRoute(
          path: '/intro',
          builder: (context, state) => Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => context.push('/'),
                child: const Text('next'),
              ),
            ),
          ),
        ),
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) => Scaffold(
            body: shell,
            bottomNavigationBar: BottomNavigationBar(
              currentIndex: shell.currentIndex,
              onTap: (index) => shell.goBranch(index),
              items: const [
                BottomNavigationBarItem(icon: Icon(Icons.map), label: 'Home'),
                BottomNavigationBarItem(
                  icon: Icon(Icons.person),
                  label: 'Profile',
                ),
              ],
            ),
          ),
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
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.tap(find.text('next'));
    await tester.pumpAndSettle();
    expect(_homeBuilds, 1);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('open-place'));
    await tester.pumpAndSettle();

    expect(_homeBuilds, 1);
    expect(_homeDisposals, 0);
    expect(find.text('home'), findsOneWidget);
    expect(PlacePinBridge.pending.value?.place.id, 'favorite-1');
    expect(PlacePinBridge.pending.value?.place.mapboxId, 'poi.mango');
  });
}
