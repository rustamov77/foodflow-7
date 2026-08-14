import 'package:flutter_test/flutter_test.dart';
import 'package:food_flow/providers/catalog_provider.dart';

void main() {
  late CatalogProvider catalog;

  // Constructed without a repository -> offline mode using bundled seed data.
  setUp(() => catalog = CatalogProvider());
  tearDown(() => catalog.dispose());

  test('offline catalog exposes the full seed menu', () {
    expect(catalog.isLoadingDishes, isFalse);
    expect(catalog.filteredDishes.length, CatalogProvider.seedDishes.length);
  });

  test('category filter narrows to that category', () {
    catalog.toggleCategory('Pizza');
    expect(catalog.filteredDishes.every((d) => d.category == 'Pizza'), isTrue);
    expect(catalog.filteredDishes, isNotEmpty);
  });

  test('tapping the same category again resets the filter', () {
    catalog.toggleCategory('Pizza');
    catalog.toggleCategory('Pizza');
    expect(catalog.selectedCategory, isNull);
    expect(catalog.filteredDishes.length, CatalogProvider.seedDishes.length);
  });

  test('search matches name case-insensitively', () {
    catalog.setSearchQuery('BURG');
    expect(catalog.filteredDishes.map((d) => d.id), contains('burger'));
    expect(catalog.filteredDishes.every((d) => d.name.toLowerCase().contains('burg')), isTrue);
  });

  test('search and category apply together', () {
    catalog.toggleCategory('Pizza');
    catalog.setSearchQuery('salmon'); // salmon is Sushi, filtered out by category
    expect(catalog.filteredDishes, isEmpty);
  });

  test('unmatched query yields empty state', () {
    catalog.setSearchQuery('zzzz');
    expect(catalog.filteredDishes, isEmpty);
  });
}
