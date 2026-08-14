import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models.dart';
import '../providers/catalog_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/favorites_provider.dart';
import '../providers/locale_provider.dart';
import '../theme.dart';
import '../widgets/cart_actions.dart';
import '../widgets/common.dart';
import '../widgets/fly_to_cart.dart';
import '../widgets/floating_cart_button.dart';

String dishHeroTag(String id) => 'dish-hero-$id';

/// Routes the dish detail with a soft fade so the Hero flight is the star.
Route<void> dishDetailRoute(String dishId) {
  return PageRouteBuilder<void>(
    transitionDuration: const Duration(milliseconds: 320),
    reverseTransitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (_, _, _) => Material(
      color: AppColors.screenBg,
      child: DishDetailScreen(dishId: dishId),
    ),
    transitionsBuilder: (_, anim, _, child) => FadeTransition(
      opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
      child: child,
    ),
  );
}

class DishDetailScreen extends StatefulWidget {
  final String dishId;
  const DishDetailScreen({super.key, required this.dishId});

  @override
  State<DishDetailScreen> createState() => _DishDetailScreenState();
}

class _DishDetailScreenState extends State<DishDetailScreen> {
  int _qty = 1;

  /// Brief "Added ✓" confirmation on the bottom button after a successful add.
  bool _justAdded = false;
  Timer? _addedTimer;

  void _inc() => setState(() => _qty++);
  void _dec() => setState(() => _qty = _qty > 1 ? _qty - 1 : 1);

  /// Called once the dish actually lands in the cart. We stay on the screen
  /// (the emoji flew into the floating cart) and flash the confirmation.
  void _onAdded() {
    if (!mounted) return;
    setState(() => _justAdded = true);
    _addedTimer?.cancel();
    _addedTimer = Timer(const Duration(milliseconds: 1100), () {
      if (mounted) setState(() => _justAdded = false);
    });
  }

  @override
  void dispose() {
    _addedTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dish = context.read<CatalogProvider>().dishById(widget.dishId);
    final isFav = context.select<FavoritesProvider, bool>((f) => f.isFav(dish.id));
    final tag = dishHeroTag(dish.id);
    final t = context.watch<LocaleProvider>().t;

    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.only(bottom: 112),
          children: [
            // Hero
            Container(
              height: 322,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: dish.color,
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(42)),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (dish.hasImage)
                    Positioned.fill(
                      child: Hero(
                        tag: tag,
                        child: Image.network(
                          dish.imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) =>
                              Center(child: Text(dish.emoji, style: const TextStyle(fontSize: 150))),
                        ),
                      ),
                    )
                  else
                    Hero(tag: tag, child: Text(dish.emoji, style: const TextStyle(fontSize: 150))),
                  Positioned(
                    top: 54,
                    left: 22,
                    child: CircleIconButton(
                      glyph: '←',
                      fontSize: 21,
                      color: AppColors.textDark,
                      background: Colors.white.withValues(alpha: 0.94),
                      onTap: () => Navigator.of(context).pop(),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(dish.name,
                            style: baloo(size: 26, weight: FontWeight.w800, height: 1.08)),
                      ),
                      const SizedBox(width: 12),
                      Text(money(dish.price),
                          style: baloo(size: 25, weight: FontWeight.w800, color: AppColors.primary)),
                    ],
                  ),
                  const SizedBox(height: 11),
                  Row(
                    children: [
                      Text('⭐ ${dish.rating}',
                          style: nunito(size: 13, weight: FontWeight.w800, color: AppColors.starGold)),
                      const SizedBox(width: 16),
                      Text('🕒 ${t.min2030}',
                          style: nunito(size: 13, weight: FontWeight.w800, color: AppColors.textMuted)),
                      const SizedBox(width: 16),
                      Text('🛵 ${t.free}',
                          style: nunito(size: 13, weight: FontWeight.w800, color: AppColors.green)),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(dish.description,
                      style: nunito(
                          size: 14, weight: FontWeight.w600, color: AppColors.textBody, height: 1.55)),
                  const SizedBox(height: 22),
                  Text('${t.whatsInside} 🍽️', style: baloo(size: 17, weight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final ing in dish.tags)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(999),
                            boxShadow: softShadow(blur: 15, y: 7, opacity: 0.09),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(ing.emoji, style: const TextStyle(fontSize: 16)),
                              const SizedBox(width: 7),
                              Text(ing.label,
                                  style: nunito(size: 13, weight: FontWeight.w700, color: AppColors.textSoft)),
                            ],
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(t.quantity, style: baloo(size: 17, weight: FontWeight.w700)),
                      Row(
                        children: [
                          StepperButton(
                            glyph: '−',
                            background: Colors.white,
                            color: AppColors.primary,
                            shadow: softShadow(blur: 15, y: 7, opacity: 0.12),
                            onTap: _dec,
                          ),
                          const SizedBox(width: 18),
                          SizedBox(
                            width: 30,
                            child: TweenAnimationBuilder<double>(
                              key: ValueKey(_qty),
                              tween: Tween(begin: 0.7, end: 1.0),
                              duration: const Duration(milliseconds: 260),
                              curve: Curves.easeOutBack,
                              builder: (_, s, child) => Transform.scale(scale: s, child: child),
                              child: Text('$_qty',
                                  textAlign: TextAlign.center,
                                  style: baloo(size: 25, weight: FontWeight.w800)),
                            ),
                          ),
                          const SizedBox(width: 18),
                          StepperButton(
                            glyph: '+',
                            fontSize: 29,
                            background: AppColors.primary,
                            color: Colors.white,
                            shadow: [
                              BoxShadow(
                                color: AppColors.primary.withValues(alpha: 0.38),
                                blurRadius: 18,
                                offset: const Offset(0, 9),
                              ),
                            ],
                            onTap: _inc,
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        // Add to cart bar
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [AppColors.screenBg, Color(0x00FFF6E9)],
                stops: [0.55, 1],
              ),
            ),
            child: FlyToCartButton(
              emoji: dish.emoji,
              // Skip the flight when the add will be blocked (conflict) so it
              // doesn't imply success before the dialog.
              shouldFly: () {
                final cart = context.read<CartProvider>();
                return cart.restaurantId == null || cart.restaurantId == dish.restaurantId;
              },
              // Stay on the screen after adding (Yandex-Eats style): the emoji
              // flies into the floating cart and the badge grows, so the user
              // can keep browsing. They open the cart via the floating button.
              onAdd: () => addDishToCart(
                context,
                dish,
                qty: _qty,
                onAdded: _onAdded,
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 18),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.42),
                      blurRadius: 32,
                      offset: const Offset(0, 18),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(_justAdded ? '${t.added} ✓' : '${t.addToCart} 🛒',
                        style: baloo(size: 18, weight: FontWeight.w800, color: Colors.white)),
                    Text(money(dish.price * _qty),
                        style: baloo(size: 19, weight: FontWeight.w800, color: Colors.white)),
                  ],
                ),
              ),
            ),
          ),
        ),
        // Pinned favorite button — kept out of the scrollable hero so it stays
        // visible regardless of scroll position.
        Positioned(
          top: 54,
          right: 22,
          child: CircleIconButton(
            glyph: isFav ? '❤️' : '🤍',
            background: Colors.white.withValues(alpha: 0.94),
            onTap: () {
              HapticFeedback.lightImpact();
              context.read<FavoritesProvider>().toggle(dish.id);
            },
          ),
        ),
        // Floating cart pinned above the add-to-cart bar — always visible and a
        // valid fly-to-cart landing target regardless of scroll position.
        Positioned(
          bottom: 116,
          right: 22,
          child: const FloatingCartButton(),
        ),
      ],
    );
  }
}
