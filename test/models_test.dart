import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_flow/models.dart';
import 'package:food_flow/providers/catalog_provider.dart';

void main() {
  test('hex <-> Color round-trips (6-digit RGB, opaque)', () {
    expect(colorFromHex('FFE0D2'), const Color(0xFFFFE0D2));
    expect(colorFromHex('#FFE0D2'), const Color(0xFFFFE0D2));
    expect(hexFromColor(const Color(0xFFFFE0D2)), 'FFE0D2');
  });

  test('colorFromHex falls back on garbage input', () {
    expect(colorFromHex('nope'), const Color(0xFFFFF6E9));
    expect(colorFromHex(null), const Color(0xFFFFF6E9));
  });

  test('Dish.toFirestore stores colour as hex and includes order when given', () {
    final dish = CatalogProvider.seedDishes.first; // pizza
    final map = dish.toFirestore(order: 3);
    expect(map['color'], 'FFE0D2');
    expect(map['price'], 12.99);
    expect(map['order'], 3);
    expect(map['imageUrl'], '');
    expect((map['tags'] as List).first, {'emoji': '🧀', 'label': 'Mozzarella'});
  });

  test('order is omitted when not provided', () {
    final map = CatalogProvider.seedDishes.first.toFirestore();
    expect(map.containsKey('order'), isFalse);
  });

  test('Dish falls back to emoji when imageUrl is empty', () {
    expect(CatalogProvider.seedDishes.first.hasImage, isFalse);
  });
}
