import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models.dart';
import '../providers/cart_provider.dart';
import '../providers/catalog_provider.dart';
import '../providers/locale_provider.dart';
import '../theme.dart';

/// Adds [dish] (×[qty]) to the cart. When the cart already holds items from a
/// different restaurant, shows a "start a new order?" dialog and, on confirm,
/// clears the cart before adding. [onAdded] runs once the dish is in the cart.
Future<void> addDishToCart(
  BuildContext context,
  Dish dish, {
  int qty = 1,
  VoidCallback? onAdded,
}) async {
  final cart = context.read<CartProvider>();
  final catalog = context.read<CatalogProvider>();
  final t = context.read<LocaleProvider>().t;
  final restaurant = catalog.restaurantById(dish.restaurantId);

  // Central guard: a closed restaurant can't receive orders — enforced here so
  // every add path (Home grid, restaurant grid, dish detail) is covered, not
  // just the ones with a dimmed button.
  if (restaurant != null && !restaurant.isOpen) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(t.closedBanner)));
    return;
  }

  if (cart.add(dish.id, qty, dish.restaurantId) == AddResult.added) {
    onAdded?.call();
    return;
  }

  // Conflict — the cart belongs to a different restaurant.
  final oldName = catalog.restaurantById(cart.restaurantId ?? '')?.name ?? t.yourCart;
  final newName = restaurant?.name ?? '';

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(t.startNewOrder, style: baloo(size: 18, weight: FontWeight.w800)),
      content: Text(
        t.cartConflictMessage(oldName, newName),
        style: nunito(size: 14, weight: FontWeight.w600, color: AppColors.textBody, height: 1.4),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(t.cancel,
              style: nunito(size: 14, weight: FontWeight.w800, color: AppColors.textMuted)),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(t.clearAndAdd,
              style: nunito(size: 14, weight: FontWeight.w800, color: Colors.white)),
        ),
      ],
    ),
  );

  if (confirmed == true) {
    cart.clearAndAdd(dish.id, qty, dish.restaurantId);
    onAdded?.call();
  }
}
