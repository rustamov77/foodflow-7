import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:food_flow/providers/catalog_provider.dart';
import 'package:food_flow/providers/cart_provider.dart';
import 'package:food_flow/providers/favorites_provider.dart';

void main() {
  late CatalogProvider catalog;
  setUp(() => catalog = CatalogProvider());
  tearDown(() => catalog.dispose());

  test('new session starts with an empty cart when nothing is saved', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final cart = CartProvider(prefs, catalog);
    expect(cart.isEmpty, isTrue);
    expect(cart.cartCount, 0);
  });

  test('cart persists across sessions and totals use catalog prices', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final first = CartProvider(prefs, catalog);
    first.add('pizza', 2, 'r'); // 12.99 * 2

    final second = CartProvider(prefs, catalog);
    expect(second.lines.length, 1);
    expect(second.lines.first.id, 'pizza');
    expect(second.lines.first.qty, 2);
    expect(second.subtotal, closeTo(25.98, 0.001));
  });

  test('removing the last unit clears the item from the persisted cart', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final first = CartProvider(prefs, catalog);
    first.add('burger', 1, 'r');
    first.decrement('burger'); // qty hits 0 -> removed

    final second = CartProvider(prefs, catalog);
    expect(second.isEmpty, isTrue);
  });

  test('favourites persist across sessions', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final first = FavoritesProvider(prefs);
    first.toggle('sushi');

    final second = FavoritesProvider(prefs);
    expect(second.isFav('sushi'), isTrue);
    expect(second.isFav('pizza'), isFalse);
  });
}
