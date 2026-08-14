import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models.dart';
import '../providers/cart_provider.dart';
import '../providers/favorites_provider.dart';
import '../screens/dish_detail_screen.dart';
import '../theme.dart';
import 'cart_actions.dart';
import 'common.dart';
import 'fly_to_cart.dart';
import 'pressable.dart';

/// Shared 2-column grid delegate for dish cards (Home + restaurant screen).
const SliverGridDelegateWithFixedCrossAxisCount kDishGridDelegate =
    SliverGridDelegateWithFixedCrossAxisCount(
  crossAxisCount: 2,
  mainAxisSpacing: 16,
  crossAxisSpacing: 16,
  mainAxisExtent: 250,
);

/// The tappable dish card used on Home and on the restaurant screen. Tapping the
/// card opens the dish detail; the + button adds to cart (with the
/// different-restaurant conflict dialog). Pass [canAdd] = false to disable the
/// + button (e.g. when the restaurant is closed).
class DishCard extends StatelessWidget {
  final Dish dish;
  final bool canAdd;

  /// Disable the image Hero when this card also appears on the source route
  /// (e.g. the restaurant screen, opened from Home) to avoid a dish-hero flight
  /// competing with the restaurant-logo flight.
  final bool heroEnabled;

  const DishCard({
    super.key,
    required this.dish,
    this.canAdd = true,
    this.heroEnabled = true,
  });

  @override
  Widget build(BuildContext context) {
    // The heart is the only reactive bit — rebuild the card only when this
    // dish's favourite flag changes.
    final isFav = context.select<FavoritesProvider, bool>((f) => f.isFav(dish.id));

    return GestureDetector(
      onTap: () => Navigator.of(context).push(dishDetailRoute(dish.id)),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          boxShadow: softShadow(blur: 28, y: 14, opacity: 0.10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                Container(
                  height: 108,
                  decoration: BoxDecoration(
                    color: dish.color,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  clipBehavior: Clip.antiAlias,
                  alignment: Alignment.center,
                  child: HeroMode(
                    enabled: heroEnabled,
                    child: Hero(
                      tag: dishHeroTag(dish.id),
                      child: dish.hasImage
                          ? DishImage(dish: dish, emojiSize: 54, borderRadius: 20)
                          : Text(dish.emoji, style: const TextStyle(fontSize: 54)),
                    ),
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: PressableScale(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      context.read<FavoritesProvider>().toggle(dish.id);
                    },
                    child: Container(
                      width: 31,
                      height: 31,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.92),
                        shape: BoxShape.circle,
                        boxShadow: const [
                          BoxShadow(color: Color(0x1A000000), blurRadius: 8, offset: Offset(0, 3)),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: Text(isFav ? '❤️' : '🤍', style: const TextStyle(fontSize: 14)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              dish.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: baloo(size: 15, weight: FontWeight.w700, height: 1.1),
            ),
            const SizedBox(height: 3),
            Text(
              '⭐ ${dish.rating} · ${dish.category}',
              style: nunito(size: 12, weight: FontWeight.w700, color: AppColors.textMuted),
            ),
            const SizedBox(height: 11),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.peach,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      money(dish.price),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: baloo(size: 16, weight: FontWeight.w800, color: AppColors.primary),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                if (canAdd)
                  FlyToCartButton(
                    emoji: dish.emoji,
                    // Skip the flight when the tap won't add (different-restaurant
                    // conflict) — the dialog fires via onAdd instead.
                    shouldFly: () {
                      final cart = context.read<CartProvider>();
                      return cart.restaurantId == null ||
                          cart.restaurantId == dish.restaurantId;
                    },
                    onAdd: () => addDishToCart(context, dish),
                    child: _addCircle(AppColors.primary),
                  )
                else
                  // Restaurant closed — non-interactive, dimmed +.
                  Opacity(opacity: 0.4, child: _addCircle(AppColors.textFaint)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _addCircle(Color color) => Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: color == AppColors.primary
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.38),
                    blurRadius: 16,
                    offset: const Offset(0, 9),
                  ),
                ]
              : null,
        ),
        alignment: Alignment.center,
        child: Text('+',
            style: baloo(size: 25, weight: FontWeight.w700, color: Colors.white, height: 1)),
      );
}
