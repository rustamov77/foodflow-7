import 'package:flutter_test/flutter_test.dart';
import 'package:food_flow/providers/catalog_provider.dart';

void main() {
  late CatalogProvider catalog;
  setUp(() => catalog = CatalogProvider()); // offline (no repository)
  tearDown(() => catalog.dispose());

  test('allDishes exposes the full unfiltered list offline', () {
    expect(catalog.allDishes.length, CatalogProvider.seedDishes.length);
  });

  test('saveDish / deleteDish are safe no-ops without a repository', () async {
    // Should not throw when there is no Firestore backend.
    await catalog.saveDish('pizza', CatalogProvider.seedDishes.first);
    await catalog.deleteDish('pizza');
    expect(catalog.allDishes.length, CatalogProvider.seedDishes.length);
  });
}
