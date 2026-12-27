import 'package:bullymap/data/datasources/local/app_database.dart';
import 'package:bullymap/data/repositories/place_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late PlaceRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = PlaceRepository(db);
  });

  tearDown(() => db.close());

  test('maps the stored logo url to the pinned location', () async {
    await repository.insertLocalPlace(
      name: 'Mango Eatery',
      category: 'Restaurants',
      latitude: 10.3157,
      longitude: 123.8854,
      email: 'mango@example.com',
      logoUrl: '  https://cdn.example.com/logo.png  ',
    );

    final location = (await repository.getLocalPlacesByCategory('Restaurants'))
        .single;

    expect(location.logoUrl, 'https://cdn.example.com/logo.png');
  });

  test('keeps a blank logo url null', () async {
    await repository.insertLocalPlace(
      name: 'Mango Eatery',
      category: 'Restaurants',
      latitude: 10.3157,
      longitude: 123.8854,
      email: 'mango@example.com',
      logoUrl: '   ',
    );

    final location = (await repository.getLocalPlacesByCategory('Restaurants'))
        .single;

    expect(location.logoUrl, isNull);
  });
}
