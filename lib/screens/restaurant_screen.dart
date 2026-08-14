import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_text.dart';
import '../models.dart';
import '../providers/catalog_provider.dart';
import '../providers/locale_provider.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/dish_card.dart';
import '../widgets/floating_cart_button.dart';

/// Hero tag connecting a restaurant chip/tile to its screen cover.
String restaurantHeroTag(String id) => 'restaurant-hero-$id';

/// A restaurant's page: a cover header (logo/name/rating/delivery/description),
/// local category chips and the grid of its dishes.
class RestaurantScreen extends StatefulWidget {
  final String restaurantId;
  const RestaurantScreen({super.key, required this.restaurantId});

  @override
  State<RestaurantScreen> createState() => _RestaurantScreenState();
}

class _RestaurantScreenState extends State<RestaurantScreen> {
  /// Local category filter within this restaurant (null = all).
  String? _localCategory;

  @override
  Widget build(BuildContext context) {
    // Depend only on catalog content versions — not a plain watch, which would
    // rebuild every 4.5s on the promo banner tick.
    context.select<CatalogProvider, (int, int)>(
        (c) => (c.restaurantsVersion, c.dishesVersion));
    final catalog = context.read<CatalogProvider>();
    final t = context.watch<LocaleProvider>().t;
    final restaurant = catalog.restaurantById(widget.restaurantId);

    if (restaurant == null) {
      return Scaffold(
        backgroundColor: AppColors.screenBg,
        body: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 12),
              HeaderBar(title: t.restaurants, onBack: () => Navigator.of(context).pop()),
            ],
          ),
        ),
      );
    }

    // Dishes of this restaurant. While NO dish is assigned anywhere yet, fall
    // back to the whole catalog so the page isn't empty during migration.
    final all = catalog.allDishes;
    final anyAssigned = all.any((d) => d.restaurantId.isNotEmpty);
    var dishes =
        anyAssigned ? all.where((d) => d.restaurantId == restaurant.id).toList() : all;
    if (_localCategory != null) {
      dishes = dishes.where((d) => d.category == _localCategory).toList();
    }

    return Scaffold(
      backgroundColor: AppColors.screenBg,
      body: Stack(
        children: [
          ListView(
            // Extra bottom inset so the last dishes can scroll clear of the
            // floating cart button.
            padding: const EdgeInsets.only(bottom: 104),
            children: [
              _cover(context, restaurant),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _info(restaurant, t),
                if (!restaurant.isOpen) ...[
                  const SizedBox(height: 14),
                  _closedBanner(t),
                ],
                if (restaurant.categories.length > 1) ...[
                  const SizedBox(height: 18),
                  _categoryChips(restaurant, t),
                ],
                const SizedBox(height: 18),
                Text(t.menu.toUpperCase(),
                    style: nunito(
                        size: 11,
                        weight: FontWeight.w800,
                        color: AppColors.primary,
                        letterSpacing: 0.9)),
                const SizedBox(height: 12),
                if (dishes.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Text(t.noDishesYet,
                          style: nunito(
                              size: 14, weight: FontWeight.w600, color: AppColors.textMuted)),
                    ),
                  )
                else
                  GridView.builder(
                    shrinkWrap: true,
                    primary: false,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: dishes.length,
                    gridDelegate: kDishGridDelegate,
                    // Closed restaurant → dishes can't be added to the cart.
                    // heroEnabled:false so opening this screen from Home doesn't
                    // fly every dish alongside the restaurant-logo Hero.
                    itemBuilder: (_, i) =>
                        DishCard(dish: dishes[i], canAdd: restaurant.isOpen, heroEnabled: false),
                  ),
              ],
            ),
          ),
            ],
          ),
          // Pinned so it never scrolls off — always visible and a valid
          // fly-to-cart landing target regardless of scroll position.
          Positioned(
            bottom: MediaQuery.of(context).padding.bottom + 24,
            right: 22,
            child: const FloatingCartButton(),
          ),
        ],
      ),
    );
  }

  Widget _cover(BuildContext context, Restaurant r) {
    return SizedBox(
      height: 220,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Wide cover — same widget as the Home big card, so the Hero flies
          // cover→cover.
          Hero(
            tag: restaurantHeroTag(r.id),
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(30)),
              child: RestaurantCover(restaurant: r, emojiSize: 96),
            ),
          ),
          if (!r.isOpen)
            IgnorePointer(child: Container(color: Colors.black.withValues(alpha: 0.32))),
          Positioned(
            top: MediaQuery.of(context).padding.top + 8,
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
    );
  }

  Widget _info(Restaurant r, AppText t) {
    final feeText = r.freeDelivery ? t.free : money(r.deliveryFee);
    final feeColor = r.freeDelivery ? AppColors.green : AppColors.textMuted;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(r.name, style: baloo(size: 24, weight: FontWeight.w800)),
        const SizedBox(height: 8),
        Row(
          children: [
            Text('⭐ ${r.rating}',
                style: nunito(size: 13, weight: FontWeight.w800, color: AppColors.starGold)),
            const SizedBox(width: 16),
            Text('🕒 ${r.deliveryTimeLabel}',
                style: nunito(size: 13, weight: FontWeight.w800, color: AppColors.textMuted)),
            const SizedBox(width: 16),
            Text('🛵 $feeText',
                style: nunito(size: 13, weight: FontWeight.w800, color: feeColor)),
          ],
        ),
        if (r.description.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(r.description,
              style: nunito(size: 14, weight: FontWeight.w600, color: AppColors.textBody, height: 1.5)),
        ],
      ],
    );
  }

  Widget _closedBanner(AppText t) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.peach,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Text('🔒', style: TextStyle(fontSize: 18)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(t.closedBanner,
                style: nunito(size: 13, weight: FontWeight.w800, color: AppColors.primary)),
          ),
        ],
      ),
    );
  }

  Widget _categoryChips(Restaurant r, AppText t) {
    Widget chip(String? cat, String label) {
      final selected = _localCategory == cat;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _localCategory = cat),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.white,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: selected ? AppColors.primary : AppColors.divider, width: 1.5),
          ),
          child: Text(label,
              style: nunito(
                  size: 13,
                  weight: FontWeight.w800,
                  color: selected ? Colors.white : AppColors.textSoft)),
        ),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        chip(null, t.seeAll),
        for (final c in r.categories) chip(c, c),
      ],
    );
  }
}
