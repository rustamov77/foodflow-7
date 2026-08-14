import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:food_flow/models.dart';
import 'package:food_flow/providers/cart_provider.dart';
import 'package:food_flow/providers/catalog_provider.dart';
import 'package:food_flow/providers/payment_provider.dart';

void main() {
  Future<CartProvider> buildCart() async {
    final prefs = await SharedPreferences.getInstance();
    final catalog = CatalogProvider();
    addTearDown(catalog.dispose);
    final cart = CartProvider(prefs, catalog);
    addTearDown(cart.dispose);
    return cart;
  }

  test('standard delivery: free over \$25, otherwise \$2.99', () async {
    SharedPreferences.setMockInitialValues({});
    final cart = await buildCart();

    cart.add('smoothie', 1, 'r'); // 4.25 < 25
    expect(cart.deliveryOption, DeliveryOption.standard);
    expect(cart.delivery, closeTo(2.99, 0.001));

    cart.add('pizza', 2, 'r'); // + 25.98 -> 30.23 >= 25
    expect(cart.delivery, 0);
  });

  test('express delivery is a flat \$3.99 and is added to total', () async {
    SharedPreferences.setMockInitialValues({});
    final cart = await buildCart();
    cart.add('pizza', 2, 'r'); // 25.98

    cart.setDeliveryOption(DeliveryOption.express);
    expect(cart.delivery, closeTo(3.99, 0.001));
    expect(cart.total, closeTo(25.98 + 3.99 + 25.98 * 0.05, 0.001));
  });

  test('delivery option persists across sessions', () async {
    SharedPreferences.setMockInitialValues({});
    final first = await buildCart();
    first.setDeliveryOption(DeliveryOption.express);

    final second = await buildCart();
    expect(second.deliveryOption, DeliveryOption.express);
  });

  test('payment defaults to cash and persists the selected card', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final p1 = PaymentProvider(prefs);
    expect(p1.selected.id, 'cash'); // un-removable default
    p1.addCard(brand: 'Visa', last4: '4242', expiry: '12/30'); // auto-selects it
    final cardId = p1.methods.firstWhere((m) => m.type == PaymentType.card).id;
    expect(p1.selected.id, cardId);

    final p2 = PaymentProvider(prefs);
    expect(p2.selected.id, cardId);
  });

  test('OrderModel serialises paymentMethod', () {
    const order = OrderModel(
      id: '',
      items: [],
      total: 10,
      status: 'placed',
      createdAt: null,
      address: 'x',
      paymentMethod: 'Payme',
    );
    expect(order.toFirestore()['paymentMethod'], 'Payme');
  });
}
