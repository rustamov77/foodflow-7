import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:food_flow/providers/catalog_provider.dart';
import 'package:food_flow/providers/cart_provider.dart';

void main() {
  test('dishByIdOrNull returns null for an unknown id', () {
    final catalog = CatalogProvider();
    addTearDown(catalog.dispose);
    expect(catalog.dishByIdOrNull('pizza')?.id, 'pizza');
    expect(catalog.dishByIdOrNull('ghost'), isNull);
  });

  test('cart drops lines whose dish is no longer in the catalog', () async {
    SharedPreferences.setMockInitialValues({
      'buttercup.cart': jsonEncode([
        {'id': 'pizza', 'qty': 1},
        {'id': 'ghost', 'qty': 2},
      ]),
    });
    final prefs = await SharedPreferences.getInstance();
    final catalog = CatalogProvider(); // offline: seed dishes, loaded
    addTearDown(catalog.dispose);

    final cart = CartProvider(prefs, catalog);
    addTearDown(cart.dispose);

    // 'ghost' isn't a seed dish, so it's pruned; 'pizza' stays.
    expect(cart.lines.map((l) => l.id).toList(), ['pizza']);
    expect(cart.subtotal, closeTo(12.99, 0.001));
  });

  test('increment / decrement do not crash for a missing id', () {
    SharedPreferences.setMockInitialValues({});
    final catalog = CatalogProvider();
    addTearDown(catalog.dispose);
    final cart = CartProvider(null, catalog);
    addTearDown(cart.dispose);

    // Should be safe no-ops (no StateError).
    cart.increment('nope');
    cart.decrement('nope');
    expect(cart.isEmpty, isTrue);
  });
}
