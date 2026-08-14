import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../models.dart';
import '../providers/catalog_provider.dart';
import '../providers/locale_provider.dart';
import '../providers/location_provider.dart';
import '../providers/navigation_provider.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/dish_card.dart';
import '../widgets/pressable.dart';
import '../l10n/app_text.dart';
import 'map_screen.dart';
import 'restaurant_screen.dart';

/// Home — a Yandex-Eats-style restaurant storefront: address, search, a stories
/// strip of restaurant logos, promo carousel, quick filters, a "Popular" strip
/// and the main vertical list of big restaurant cards. Search replaces the
/// filter/popular/list area with Restaurants + Dishes result sections.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Anchor for the "All restaurants" header, so a promo-banner tap can scroll
  // it into view via [Scrollable.ensureVisible].
  final GlobalKey _menuSectionKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final t = context.watch<LocaleProvider>().t;
    // Rebuild the layout on slices that change section visibility/content — the
    // 4.5s promo tick (banner) isn't selected, so it won't churn Home. The query
    // is the full string (not a bool) so each keystroke refreshes results; the
    // dishes stream error bumps dishesVersion, so it's covered too.
    context.select<CatalogProvider, (String, bool, bool, int, int, String?, int)>(
      (c) => (
        c.searchQuery.trim(),
        c.isLoadingRestaurants,
        c.isLoadingDishes,
        c.restaurantsVersion,
        c.dishesVersion,
        c.selectedCategory,
        c.filtersVersion,
      ),
    );
    final catalog = context.read<CatalogProvider>();
    final searching = catalog.searchQuery.trim().isNotEmpty;

    return CustomScrollView(
      slivers: [
        const SliverToBoxAdapter(child: SizedBox(height: 8)),
        const SliverToBoxAdapter(child: _Header()),
        const SliverToBoxAdapter(child: _SearchBar()),
        SliverToBoxAdapter(child: _RestaurantStories(t: t)),
        SliverToBoxAdapter(child: _PromoCarousel(menuKey: _menuSectionKey)),
        if (searching)
          ..._searchSlivers(context, t, catalog)
        else
          ..._browseSlivers(context, t, catalog),
        const SliverToBoxAdapter(child: SizedBox(height: 104)),
      ],
    );
  }

  List<Widget> _browseSlivers(BuildContext context, AppText t, CatalogProvider catalog) {
    final restaurants = catalog.filteredRestaurants;
    final popular = catalog.popularRestaurants;
    final showPopular = !catalog.hasActiveFilters && popular.isNotEmpty;
    return [
      SliverToBoxAdapter(child: _FilterChips(t: t)),
      if (showPopular) ...[
        SliverToBoxAdapter(child: _SectionHeader('${t.popular} 🔥', topPad: 18)),
        SliverToBoxAdapter(child: _PopularStrip(restaurants: popular, t: t)),
      ],
      SliverToBoxAdapter(child: _SectionHeader(t.allRestaurants, topPad: 18, key: _menuSectionKey)),
      if (catalog.isLoadingRestaurants)
        SliverList.builder(
          itemCount: 3,
          itemBuilder: (_, _) => const Padding(
            padding: EdgeInsets.fromLTRB(22, 0, 22, 16),
            child: _BigCardSkeleton(),
          ),
        )
      else if (restaurants.isEmpty)
        SliverToBoxAdapter(child: _NoResultsState(t: t))
      else
        SliverList.builder(
          itemCount: restaurants.length,
          itemBuilder: (_, i) => Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 16),
            child: _RestaurantBigCard(restaurant: restaurants[i], t: t),
          ),
        ),
    ];
  }

  List<Widget> _searchSlivers(BuildContext context, AppText t, CatalogProvider catalog) {
    final restaurants = catalog.filteredRestaurants;
    final dishes = catalog.filteredDishes;
    return [
      if (restaurants.isNotEmpty) ...[
        SliverToBoxAdapter(child: _SectionHeader(t.restaurants, topPad: 18)),
        SliverList.builder(
          itemCount: restaurants.length,
          itemBuilder: (_, i) => Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 16),
            child: _RestaurantBigCard(restaurant: restaurants[i], t: t),
          ),
        ),
      ],
      if (dishes.isNotEmpty) ...[
        SliverToBoxAdapter(child: _SectionHeader(t.dishes, topPad: 18)),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(22, 14, 22, 0),
          sliver: SliverGrid.builder(
            gridDelegate: kDishGridDelegate,
            itemCount: dishes.length,
            itemBuilder: (_, i) => DishCard(dish: dishes[i]),
          ),
        ),
      ],
      if (restaurants.isEmpty &&
          dishes.isEmpty &&
          !catalog.isLoadingRestaurants &&
          !catalog.isLoadingDishes)
        SliverToBoxAdapter(child: _NoResultsState(t: t)),
    ];
  }
}

// ---- Header ----

class _Header extends StatelessWidget {
  const _Header();

  Future<void> _pickAddress(BuildContext context, LocationProvider loc) async {
    final initial = loc.hasLocation ? LatLng(loc.lat!, loc.lng!) : null;
    final result = await Navigator.of(context).push<MapPickResult>(
      MaterialPageRoute(builder: (_) => MapScreen(initial: initial)),
    );
    if (result != null) {
      loc.setManual(
        lat: result.location.latitude,
        lng: result.location.longitude,
        address: result.address,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = context.watch<LocationProvider>();
    final t = context.watch<LocaleProvider>().t;
    final text = loc.loading ? t.detectingAddress : (loc.address ?? t.chooseAddress);

    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 10, 22, 12),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _pickAddress(context, loc),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.deliverTo,
                    style: nunito(
                        size: 11, weight: FontWeight.w800, color: AppColors.primary, letterSpacing: 0.9),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Flexible(
                        child: Text('📍 $text',
                            overflow: TextOverflow.ellipsis,
                            style: baloo(size: 18, weight: FontWeight.w700)),
                      ),
                      const SizedBox(width: 6),
                      if (loc.loading)
                        const SizedBox(
                          width: 12,
                          height: 12,
                          child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                        )
                      else
                        Text('▾', style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          CircleIconButton(
            glyph: '👤',
            size: 46,
            fontSize: 20,
            onTap: () => context.read<NavigationProvider>().go(Screen.profile),
          ),
        ],
      ),
    );
  }
}

// ---- Section header ----

class _SectionHeader extends StatelessWidget {
  final String title;
  final double topPad;
  const _SectionHeader(this.title, {super.key, this.topPad = 18});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(22, topPad, 22, 12),
      child: Text(title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: baloo(size: 20, weight: FontWeight.w800)),
    );
  }
}

// ---- Search ----

class _SearchBar extends StatefulWidget {
  const _SearchBar();

  @override
  State<_SearchBar> createState() => _SearchBarState();
}

class _SearchBarState extends State<_SearchBar> {
  late final TextEditingController _controller = TextEditingController(
    text: context.read<CatalogProvider>().searchQuery,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<LocaleProvider>().t;
    final query = context.select<CatalogProvider, String>((c) => c.searchQuery);
    // Reflect a query set elsewhere (e.g. a promo-banner tap) in the field.
    if (_controller.text != query) {
      _controller.value = TextEditingValue(
        text: query,
        selection: TextSelection.collapsed(offset: query.length),
      );
    }
    final hasText = query.isNotEmpty;
    final catalog = context.read<CatalogProvider>();
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 2, 22, 16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(999),
          boxShadow: softShadow(blur: 22, y: 10, opacity: 0.08),
        ),
        child: Row(
          children: [
            const Text('🔍', style: TextStyle(fontSize: 18)),
            const SizedBox(width: 11),
            Expanded(
              child: TextField(
                controller: _controller,
                onChanged: catalog.setSearchQuery,
                textInputAction: TextInputAction.search,
                cursorColor: AppColors.primary,
                style: nunito(size: 15, weight: FontWeight.w700, color: AppColors.textDark),
                decoration: InputDecoration(
                  isCollapsed: true,
                  border: InputBorder.none,
                  hintText: t.searchHint,
                  hintStyle: nunito(size: 15, weight: FontWeight.w600, color: AppColors.textFaint),
                ),
              ),
            ),
            if (hasText)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  _controller.clear();
                  catalog.setSearchQuery('');
                },
                child: Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Text('✕',
                      style: nunito(size: 16, weight: FontWeight.w800, color: AppColors.textMuted)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ---- Restaurant stories strip ----

class _RestaurantStories extends StatelessWidget {
  final AppText t;
  const _RestaurantStories({required this.t});

  @override
  Widget build(BuildContext context) {
    final catalog = context.read<CatalogProvider>();
    if (catalog.isLoadingRestaurants) return const _StoriesSkeleton();
    final restaurants = catalog.restaurants;
    if (restaurants.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 108,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(22, 4, 22, 4),
        itemCount: restaurants.length,
        separatorBuilder: (_, _) => const SizedBox(width: 15),
        itemBuilder: (_, i) => _RestaurantChip(restaurant: restaurants[i]),
      ),
    );
  }
}

class _RestaurantChip extends StatelessWidget {
  final Restaurant restaurant;
  const _RestaurantChip({required this.restaurant});

  @override
  Widget build(BuildContext context) {
    return PressableScale(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => RestaurantScreen(restaurantId: restaurant.id)),
      ),
      child: SizedBox(
        width: 74,
        child: Column(
          children: [
            Opacity(
              opacity: restaurant.isOpen ? 1 : 0.5,
              child: Container(
                width: 66,
                height: 66,
                decoration: BoxDecoration(
                  color: restaurant.color,
                  shape: BoxShape.circle,
                  boxShadow: softShadow(blur: 18, y: 9, opacity: 0.12),
                ),
                alignment: Alignment.center,
                child: RestaurantLogo(restaurant: restaurant, size: 66, emojiSize: 31),
              ),
            ),
            const SizedBox(height: 8),
            Flexible(
              child: Text(
                restaurant.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: nunito(size: 12, weight: FontWeight.w700, color: AppColors.textSoft),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StoriesSkeleton extends StatelessWidget {
  const _StoriesSkeleton();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 108,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(22, 4, 22, 4),
        itemCount: 5,
        separatorBuilder: (_, _) => const SizedBox(width: 15),
        itemBuilder: (_, _) => const SizedBox(
          width: 74,
          child: Column(
            children: [
              SkeletonBox(width: 66, height: 66, radius: 999),
              SizedBox(height: 8),
              SkeletonBox(width: 52, height: 12, radius: 6),
            ],
          ),
        ),
      ),
    );
  }
}

// ---- Quick filter chips ----

class _FilterChips extends StatelessWidget {
  final AppText t;
  const _FilterChips({required this.t});

  @override
  Widget build(BuildContext context) {
    final catalog = context.read<CatalogProvider>();
    final chips = <Widget>[
      _chip(
        label: '🛵 ${t.freeDelivery}',
        active: catalog.isFilterActive(QuickFilter.freeDelivery),
        onTap: () => catalog.toggleFilter(QuickFilter.freeDelivery),
      ),
      _chip(
        label: '⚡ ${t.fastFilter}',
        active: catalog.isFilterActive(QuickFilter.fast),
        onTap: () => catalog.toggleFilter(QuickFilter.fast),
      ),
      _chip(
        label: '⭐ ${t.topRatedFilter}',
        active: catalog.isFilterActive(QuickFilter.topRated),
        onTap: () => catalog.toggleFilter(QuickFilter.topRated),
      ),
      for (final c in catalog.categories)
        _chip(
          label: '${c.icon} ${c.name}',
          active: catalog.selectedCategory == c.name,
          onTap: () => catalog.toggleCategory(c.name),
        ),
    ];
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(22, 0, 22, 0),
        itemCount: chips.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (_, i) => chips[i],
      ),
    );
  }

  Widget _chip({required String label, required bool active, required VoidCallback onTap}) {
    return PressableScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: active ? null : Border.all(color: AppColors.divider),
          boxShadow: active ? null : softShadow(blur: 12, y: 5, opacity: 0.06),
        ),
        child: Text(
          label,
          style: nunito(
              size: 13, weight: FontWeight.w800, color: active ? Colors.white : AppColors.textSoft),
        ),
      ),
    );
  }
}

// ---- Popular strip ----

class _PopularStrip extends StatelessWidget {
  final List<Restaurant> restaurants;
  final AppText t;
  const _PopularStrip({required this.restaurants, required this.t});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 152,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(22, 0, 22, 0),
        itemCount: restaurants.length,
        separatorBuilder: (_, _) => const SizedBox(width: 14),
        itemBuilder: (_, i) => _PopularCard(restaurant: restaurants[i], t: t),
      ),
    );
  }
}

class _PopularCard extends StatelessWidget {
  final Restaurant restaurant;
  final AppText t;
  const _PopularCard({required this.restaurant, required this.t});

  @override
  Widget build(BuildContext context) {
    final r = restaurant;
    return PressableScale(
      pressedScale: 0.97,
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => RestaurantScreen(restaurantId: r.id)),
      ),
      child: SizedBox(
        width: 160,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: SizedBox(
                height: 96,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // No Hero here — the big card owns the restaurant hero tag.
                    RestaurantCover(restaurant: r, emojiSize: 44),
                    if (!r.isOpen)
                      Container(color: Colors.black.withValues(alpha: 0.3)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(r.name,
                maxLines: 1, overflow: TextOverflow.ellipsis, style: baloo(size: 14, weight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text('⭐ ${r.rating} · 🕒 ${r.deliveryTimeLabel}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: nunito(size: 12, weight: FontWeight.w700, color: AppColors.textMuted)),
          ],
        ),
      ),
    );
  }
}

// ---- Big restaurant card (main list) ----

class _RestaurantBigCard extends StatelessWidget {
  final Restaurant restaurant;
  final AppText t;
  const _RestaurantBigCard({required this.restaurant, required this.t});

  @override
  Widget build(BuildContext context) {
    final r = restaurant;
    return PressableScale(
      pressedScale: 0.98,
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => RestaurantScreen(restaurantId: r.id)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 16 / 8,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: restaurantHeroTag(r.id),
                    child: RestaurantCover(restaurant: r, emojiSize: 66),
                  ),
                  if (!r.isOpen)
                    Container(
                      color: Colors.black.withValues(alpha: 0.4),
                      alignment: Alignment.center,
                      child: _pill(t.closed, bg: Colors.white, fg: AppColors.primary),
                    ),
                  if (r.freeDelivery)
                    Positioned(
                      top: 12,
                      left: 12,
                      child: _pill('${t.freeDelivery} 🛵', bg: AppColors.green, fg: Colors.white),
                    ),
                  Positioned(
                    bottom: 12,
                    right: 12,
                    child: _pill('🕒 ${r.deliveryTimeLabel}',
                        bg: Colors.white, fg: AppColors.textDark, shadow: true),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(r.name,
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: baloo(size: 18, weight: FontWeight.w800)),
              ),
              const SizedBox(width: 8),
              Text('⭐ ${r.rating}',
                  style: nunito(size: 14, weight: FontWeight.w800, color: AppColors.starGold)),
            ],
          ),
          if (r.categories.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(r.categories.join(', '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: nunito(size: 13, weight: FontWeight.w700, color: AppColors.textMuted)),
          ],
        ],
      ),
    );
  }

  Widget _pill(String text, {required Color bg, required Color fg, bool shadow = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        boxShadow: shadow ? softShadow(blur: 10, y: 4, opacity: 0.18) : null,
      ),
      child: Text(text, style: nunito(size: 12, weight: FontWeight.w800, color: fg)),
    );
  }
}

class _BigCardSkeleton extends StatelessWidget {
  const _BigCardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: const [
        AspectRatio(
          aspectRatio: 16 / 8,
          child: SkeletonBox(width: double.infinity, height: double.infinity, radius: 24),
        ),
        SizedBox(height: 10),
        SkeletonBox(width: 160, height: 16, radius: 6),
        SizedBox(height: 6),
        SkeletonBox(width: 210, height: 12, radius: 6),
      ],
    );
  }
}

// ---- Empty / no-results ----

class _NoResultsState extends StatelessWidget {
  final AppText t;
  const _NoResultsState({required this.t});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 40, 22, 24),
      child: Column(
        children: [
          const Text('🔍', style: TextStyle(fontSize: 56)),
          const SizedBox(height: 12),
          Text(t.noResults, style: baloo(size: 20, weight: FontWeight.w800)),
        ],
      ),
    );
  }
}

// ---- Promo carousel ----

class _PromoCarousel extends StatefulWidget {
  final GlobalKey menuKey;
  const _PromoCarousel({required this.menuKey});

  @override
  State<_PromoCarousel> createState() => _PromoCarouselState();
}

class _PromoCarouselState extends State<_PromoCarousel> {
  late final PageController _controller = PageController(
    initialPage: context.read<CatalogProvider>().banner,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final catalog = context.read<CatalogProvider>();
    final sel = context.select<CatalogProvider, ({int banner, int count})>(
      (c) => (banner: c.banner, count: c.banners.length),
    );
    final banner = sel.banner;
    final banners = catalog.banners;

    if (banners.isEmpty) {
      return const Padding(
        padding: EdgeInsets.fromLTRB(22, 0, 22, 6),
        child: SkeletonBox(height: 156, radius: 30),
      );
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_controller.hasClients && _controller.page?.round() != banner) {
        _controller.animateToPage(banner,
            duration: const Duration(milliseconds: 550), curve: Curves.easeOutCubic);
      }
    });

    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 6, 22, 6),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(30),
            child: SizedBox(
              height: 156,
              child: PageView.builder(
                controller: _controller,
                onPageChanged: catalog.setBanner,
                itemCount: banners.length,
                itemBuilder: (_, i) => _PromoCard(banners[i], menuKey: widget.menuKey),
              ),
            ),
          ),
          const SizedBox(height: 13),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (int i = 0; i < banners.length; i++)
                GestureDetector(
                  onTap: () => catalog.setBanner(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == banner ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == banner ? AppColors.primary : AppColors.dotIdle,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PromoCard extends StatelessWidget {
  final Promo promo;
  final GlobalKey menuKey;
  const _PromoCard(this.promo, {required this.menuKey});

  // Applies the promo's action (filter/search) and scrolls to the list.
  void _onTap(BuildContext context) {
    HapticFeedback.mediumImpact();
    final catalog = context.read<CatalogProvider>();
    final action = promo.action;
    if (action.startsWith('category:')) {
      final name = action.substring('category:'.length);
      catalog.setSearchQuery('');
      if (catalog.selectedCategory != name) catalog.toggleCategory(name);
    } else if (action.startsWith('search:')) {
      final cat = catalog.selectedCategory;
      if (cat != null) catalog.toggleCategory(cat);
      catalog.setSearchQuery(action.substring('search:'.length));
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final anchor = menuKey.currentContext;
      if (anchor != null) {
        Scrollable.ensureVisible(anchor,
            duration: const Duration(milliseconds: 600), curve: Curves.easeOutCubic, alignment: 0.05);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<LocaleProvider>().t;
    return PressableScale(
      pressedScale: 0.97,
      onTap: () => _onTap(context),
      child: Container(
        color: promo.color,
        padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 24),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.promoText(promo.title),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: baloo(size: 24, weight: FontWeight.w800, color: promo.fg, height: 1.05)),
                  const SizedBox(height: 6),
                  Text(t.promoText(promo.subtitle),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: nunito(
                          size: 13,
                          weight: FontWeight.w600,
                          color: promo.fg.withValues(alpha: 0.92),
                          height: 1.3)),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 7),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(999)),
                    child: Text(t.promoText(promo.cta),
                        style: baloo(size: 13, weight: FontWeight.w700, color: AppColors.primary)),
                  ),
                ],
              ),
            ),
            FloatingEmoji(promo.emoji, size: 66),
          ],
        ),
      ),
    );
  }
}
