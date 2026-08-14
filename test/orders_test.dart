import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_flow/models.dart';
import 'package:food_flow/providers/orders_provider.dart';

void main() {
  test('status maps to the correct tracking step', () {
    expect(orderStatusStep('placed'), 0);
    expect(orderStatusStep('cooking'), 1);
    expect(orderStatusStep('delivering'), 2);
    expect(orderStatusStep('delivered'), 3);
    expect(orderStatusStep('unknown'), 0);
  });

  test('OrderItem round-trips through a map', () {
    const item = OrderItem(
      id: 'pizza', name: 'Margherita', emoji: '🍕', qty: 2, price: 12.99, color: Color(0xFFFFE0D2));
    final back = OrderItem.fromMap(item.toMap());
    expect(back.id, 'pizza');
    expect(back.qty, 2);
    expect(back.price, 12.99);
    expect(item.lineTotal, closeTo(25.98, 0.001));
  });

  test('inert OrdersProvider (no repo / no auth) is a safe no-op', () async {
    final orders = OrdersProvider(null, null);
    addTearDown(orders.dispose);

    expect(orders.hasActiveOrder, isFalse);
    expect(orders.trackStep, 0);

    await orders.placeOrder(items: const [], total: 0, address: 'x'); // no-op
    await orders.updateStatus('id', 'cooking'); // no-op
    expect(await orders.watchUserOrders(null).first, isEmpty);
    expect(await orders.watchUserOrders('someuid').first, isEmpty);
    expect(orders.hasActiveOrder, isFalse);
  });
}
