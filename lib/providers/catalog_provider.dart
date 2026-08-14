import 'dart:async';
import 'package:flutter/material.dart';
import '../models.dart';
import '../services/dish_repository.dart';

/// Home quick-filter chips (multi-select, AND-combined).
enum QuickFilter { freeDelivery, fast, topRated }

/// Owns the menu data, the search/category filters and the auto-advancing promo
/// carousel (with its own timer).
///
/// When a [DishRepository] is supplied the dishes and promos are streamed live
/// from Firestore (with loading/error state). Without one (tests / offline) it
/// falls back to the bundled seed data so the app still works.
class CatalogProvider extends ChangeNotifier {
  CatalogProvider({DishRepository? repository}) : _repo = repository {
    if (_repo == null) {
      _dishes = seedDishes;
      _promos = seedPromos;
      _restaurants = seedRestaurants;
      _loadingDishes = false;
      _loadingPromos = false;
      _loadingRestaurants = false;
    } else {
      _dishSub = _repo.watchDishes().listen(_onDishes, onError: _onDishesError);
      _promoSub = _repo.watchPromos().listen(_onPromos, onError: _onPromosError);
      _restaurantSub =
          _repo.watchRestaurants().listen(_onRestaurants, onError: _onRestaurantsError);
    }
    _bannerTimer = Timer.periodic(const Duration(milliseconds: 4500), (_) {
      if (_promos.isEmpty) return;
      _banner = (_banner + 1) % _promos.length;
      notifyListeners();
    });
  }

  final DishRepository? _repo;
  StreamSubscription<List<Dish>>? _dishSub;
  StreamSubscription<List<Promo>>? _promoSub;
  StreamSubscription<List<Restaurant>>? _restaurantSub;

  // ---- Seed data (bundled fallback + source for the one-time Firestore seed) ----
  static const List<Dish> seedDishes = [
    Dish(
      id: 'pizza',
      name: 'Margherita Pizza',
      emoji: '🍕',
      color: Color(0xFFFFE0D2),
      price: 12.99,
      rating: 4.8,
      category: 'Pizza',
      description:
          'Wood-fired classic with gooey mozzarella, San Marzano tomatoes and fresh basil. A real crowd-pleaser!',
      tags: [Tag('🧀', 'Mozzarella'), Tag('🍅', 'Tomato'), Tag('🌿', 'Basil'), Tag('🫒', 'Olive Oil')],
      restaurantId: 'pizza_piazza',
    ),
    Dish(
      id: 'burger',
      name: 'Classic Cheeseburger',
      emoji: '🍔',
      color: Color(0xFFFFEFC9),
      price: 9.50,
      rating: 4.7,
      category: 'Burger',
      description:
          'Juicy beef patty, melty cheddar, crisp lettuce and our secret sauce in a toasted brioche bun.',
      tags: [Tag('🥩', 'Beef'), Tag('🧀', 'Cheddar'), Tag('🥬', 'Lettuce'), Tag('🍅', 'Tomato')],
      restaurantId: 'buttercup_kitchen',
    ),
    Dish(
      id: 'sushi',
      name: 'Salmon Sushi Set',
      emoji: '🍣',
      color: Color(0xFFD9EEE2),
      price: 15.00,
      rating: 4.9,
      category: 'Sushi',
      description:
          'Fresh Atlantic salmon over seasoned rice. Buttery, delicate and oh-so satisfying.',
      tags: [Tag('🐟', 'Salmon'), Tag('🍚', 'Rice'), Tag('🌿', 'Seaweed'), Tag('🥢', 'Wasabi')],
      restaurantId: 'sakura_sushi',
    ),
    Dish(
      id: 'salad',
      name: 'Garden Salad',
      emoji: '🥗',
      color: Color(0xFFE6F2D6),
      price: 7.99,
      rating: 4.6,
      category: 'Salad',
      description:
          'Crunchy greens, cherry tomatoes, cucumber and a zesty lemon-herb dressing. Light & bright!',
      tags: [Tag('🥬', 'Greens'), Tag('🍅', 'Tomato'), Tag('🥒', 'Cucumber'), Tag('🍋', 'Lemon')],
      restaurantId: 'green_bowl',
    ),
    Dish(
      id: 'cake',
      name: 'Choco Lava Cake',
      emoji: '🍰',
      color: Color(0xFFF7E2D2),
      price: 5.50,
      rating: 4.9,
      category: 'Dessert',
      description:
          'Warm chocolate cake with a molten gooey centre, served with a scoop of vanilla. Pure joy.',
      tags: [Tag('🍫', 'Chocolate'), Tag('🥚', 'Egg'), Tag('🍦', 'Vanilla'), Tag('🧈', 'Butter')],
      restaurantId: 'sweet_corner',
    ),
    Dish(
      id: 'smoothie',
      name: 'Berry Smoothie',
      emoji: '🥤',
      color: Color(0xFFFAD9E4),
      price: 4.25,
      rating: 4.8,
      category: 'Drinks',
      description:
          'Blended strawberries, blueberries and banana with a splash of yogurt. Berry good!',
      tags: [Tag('🍓', 'Strawberry'), Tag('🫐', 'Blueberry'), Tag('🍌', 'Banana'), Tag('🥛', 'Yogurt')],
      restaurantId: 'green_bowl',
    ),
  ];

  static const List<Promo> seedPromos = [
    Promo(title: '50% OFF', subtitle: 'On your first order over \$15', cta: 'Order now', emoji: '🍔', color: Color(0xFFE84C3D), fg: Colors.white, action: 'none'),
    Promo(title: 'Free Delivery', subtitle: 'All weekend long, no minimum', cta: 'Grab it', emoji: '🛵', color: Color(0xFF37A05A), fg: Colors.white, action: 'none'),
    Promo(title: 'Sweet Treats', subtitle: 'Desserts from \$3.50 today', cta: 'See menu', emoji: '🍰', color: Color(0xFFF6B43E), fg: Color(0xFF5A3A14), action: 'category:Dessert'),
  ];

  static const List<Restaurant> seedRestaurants = [
    Restaurant(id: 'buttercup_kitchen', name: 'Buttercup Kitchen', emoji: '🧈', color: Color(0xFFFFEFC9), rating: 4.8, deliveryTimeLabel: '20–30 min', deliveryFee: 0, categories: ['Burger', 'Salad'], description: 'Comfort classics done right — juicy burgers and fresh bowls.', isOpen: true),
    Restaurant(id: 'pizza_piazza', name: 'Pizza Piazza', emoji: '🍕', color: Color(0xFFFFE0D2), rating: 4.7, deliveryTimeLabel: '25–35 min', deliveryFee: 2.99, categories: ['Pizza'], description: 'Wood-fired pizzas with San Marzano tomatoes and gooey cheese.', isOpen: true),
    Restaurant(id: 'sakura_sushi', name: 'Sakura Sushi', emoji: '🍣', color: Color(0xFFD9EEE2), rating: 4.9, deliveryTimeLabel: '30–40 min', deliveryFee: 3.49, categories: ['Sushi'], description: 'Delicate sushi and sashimi crafted from the day’s freshest catch.', isOpen: true),
    Restaurant(id: 'green_bowl', name: 'Green Bowl', emoji: '🥗', color: Color(0xFFE6F2D6), rating: 4.6, deliveryTimeLabel: '15–25 min', deliveryFee: 0, categories: ['Salad', 'Drinks'], description: 'Bright salads, smoothies and feel-good bites.', isOpen: true),
    Restaurant(id: 'sweet_corner', name: 'Sweet Corner', emoji: '🍰', color: Color(0xFFF7E2D2), rating: 4.9, deliveryTimeLabel: '20–30 min', deliveryFee: 1.99, categories: ['Dessert', 'Drinks'], description: 'Molten cakes, pastries and sweet treats for every craving.', isOpen: false),
    Restaurant(id: 'taco_fiesta', name: 'Taco Fiesta', emoji: '🌮', color: Color(0xFFFBE7C6), rating: 4.5, deliveryTimeLabel: '25–35 min', deliveryFee: 2.49, categories: ['Tacos'], description: 'Zesty tacos and street-food favourites with a fiesta kick.', isOpen: true),
  ];

  final List<FoodCategory> categories = const [
    FoodCategory('Pizza', '🍕', Color(0xFFFFE0D2)),
    FoodCategory('Burger', '🍔', Color(0xFFFFEFC9)),
    FoodCategory('Sushi', '🍣', Color(0xFFD9EEE2)),
    FoodCategory('Salad', '🥗', Color(0xFFE6F2D6)),
    FoodCategory('Dessert', '🍰', Color(0xFFF7E2D2)),
    FoodCategory('Drinks', '🥤', Color(0xFFFAD9E4)),
    FoodCategory('Tacos', '🌮', Color(0xFFFBE7C6)),
  ];

  // ---- Live data + status ----
  List<Dish> _dishes = const [];
  List<Promo> _promos = const [];
  List<Restaurant> _restaurants = const [];
  bool _loadingDishes = true;
  bool _loadingPromos = true;
  bool _loadingRestaurants = true;
  Object? _dishesError;

  /// Bumped whenever the dish list content changes, so the grid can depend on
  /// it via `context.select` without diffing the whole list.
  int _dishesVersion = 0;

  /// All live dishes (unfiltered) — used by the admin menu manager.
  List<Dish> get allDishes => List.unmodifiable(_dishes);

  List<Promo> get banners => _promos;
  List<Restaurant> get restaurants => List.unmodifiable(_restaurants);
  bool get isLoadingDishes => _loadingDishes;
  bool get isLoadingPromos => _loadingPromos;
  bool get isLoadingRestaurants => _loadingRestaurants;
  Object? get dishesError => _dishesError;
  int get dishesVersion => _dishesVersion;

  /// Bumped whenever the restaurant list content changes, so widgets can depend
  /// on it via `context.select` (count alone misses in-place edits like isOpen).
  int _restaurantsVersion = 0;
  int get restaurantsVersion => _restaurantsVersion;

  /// Restaurant with [id], or null if it isn't in the catalog.
  Restaurant? restaurantById(String id) {
    for (final r in _restaurants) {
      if (r.id == id) return r;
    }
    return null;
  }

  /// Loaded dishes belonging to restaurant [id].
  List<Dish> dishesOfRestaurant(String id) =>
      _dishes.where((d) => d.restaurantId == id).toList();

  // ---- Filters ----
  String _searchQuery = '';
  String? _selectedCategory;
  final Set<QuickFilter> _filters = {};

  /// Bumped whenever a quick filter or the category changes, so widgets can
  /// depend on filter state via `context.select`.
  int _filtersVersion = 0;

  String get searchQuery => _searchQuery;

  /// Active category filter (matches [FoodCategory.name] / [Dish.category]).
  /// `null` means no category filter is applied.
  String? get selectedCategory => _selectedCategory;

  Set<QuickFilter> get activeFilters => Set.unmodifiable(_filters);
  int get filtersVersion => _filtersVersion;
  bool isFilterActive(QuickFilter f) => _filters.contains(f);

  /// Whether any quick filter or a category is active (hides the Popular strip).
  bool get hasActiveFilters => _filters.isNotEmpty || _selectedCategory != null;

  void toggleFilter(QuickFilter f) {
    if (!_filters.remove(f)) _filters.add(f);
    _filtersVersion++;
    notifyListeners();
  }

  // ---- Promo carousel ----
  int _banner = 0;
  int get banner => _banner;
  Timer? _bannerTimer;

  Dish dishById(String id) {
    final list = _dishes.isNotEmpty ? _dishes : seedDishes;
    return list.firstWhere((d) => d.id == id, orElse: () => list.first);
  }

  /// Returns the dish with [id], or `null` when it isn't in the catalog
  /// (unlike [dishById], which falls back to the first dish).
  Dish? dishByIdOrNull(String id) {
    final list = _dishes.isNotEmpty ? _dishes : seedDishes;
    for (final d in list) {
      if (d.id == id) return d;
    }
    return null;
  }

  /// Dishes matching the active category and search query at the same time.
  List<Dish> get filteredDishes {
    final query = _searchQuery.trim().toLowerCase();
    return _dishes.where((d) {
      final matchesCategory =
          _selectedCategory == null || d.category == _selectedCategory;
      final matchesQuery = query.isEmpty ||
          d.name.toLowerCase().contains(query) ||
          d.category.toLowerCase().contains(query);
      return matchesCategory && matchesQuery;
    }).toList();
  }

  /// Restaurants matching the active category, quick filters (AND-combined) and
  /// the search query (by name or category) at the same time.
  List<Restaurant> get filteredRestaurants {
    final query = _searchQuery.trim().toLowerCase();
    return _restaurants.where((r) {
      final matchesCategory =
          _selectedCategory == null || r.categories.contains(_selectedCategory);
      final matchesQuery = query.isEmpty ||
          r.name.toLowerCase().contains(query) ||
          r.categories.any((c) => c.toLowerCase().contains(query));
      // While searching, bypass the quick filters (their chips are hidden), so
      // an invisible "Free delivery"/"Fast"/"4.5+" can't silently hide matches.
      final matchesFilters = query.isNotEmpty || _filters.every((f) => _matchesFilter(r, f));
      return matchesCategory && matchesQuery && matchesFilters;
    }).toList();
  }

  bool _matchesFilter(Restaurant r, QuickFilter f) => switch (f) {
        QuickFilter.freeDelivery => r.freeDelivery,
        QuickFilter.fast => _deliveryLowerBound(r.deliveryTimeLabel) <= 20,
        QuickFilter.topRated => r.rating >= 4.5,
      };

  /// Lower bound (first number) of a "20–30 min" label, or a large number when
  /// it can't be parsed.
  int _deliveryLowerBound(String label) {
    final m = RegExp(r'\d+').firstMatch(label);
    return m == null ? 1 << 30 : int.parse(m.group(0)!);
  }

  /// Top-rated restaurants for the Home "Popular" strip (unfiltered).
  List<Restaurant> get popularRestaurants =>
      _restaurants.where((r) => r.rating >= 4.7).toList();

  // ---- Stream handlers ----
  void _onDishes(List<Dish> dishes) {
    _dishes = dishes;
    _loadingDishes = false;
    _dishesError = null;
    _dishesVersion++;
    notifyListeners();
  }

  void _onDishesError(Object error, StackTrace _) {
    _loadingDishes = false;
    _dishesError = error;
    _dishesVersion++;
    notifyListeners();
  }

  void _onPromos(List<Promo> promos) {
    _promos = promos;
    _loadingPromos = false;
    if (_promos.isNotEmpty) _banner = _banner % _promos.length;
    notifyListeners();
  }

  void _onPromosError(Object error, StackTrace _) {
    _loadingPromos = false;
    notifyListeners();
  }

  void _onRestaurants(List<Restaurant> restaurants) {
    _restaurants = restaurants;
    _loadingRestaurants = false;
    _restaurantsVersion++;
    notifyListeners();
  }

  void _onRestaurantsError(Object error, StackTrace _) {
    _loadingRestaurants = false;
    notifyListeners();
  }

  // ---- Actions ----
  void setSearchQuery(String q) {
    if (q == _searchQuery) return;
    _searchQuery = q;
    notifyListeners();
  }

  /// Selects a category, or clears the filter when the same one is tapped again.
  void toggleCategory(String name) {
    _selectedCategory = _selectedCategory == name ? null : name;
    _filtersVersion++;
    notifyListeners();
  }

  void setBanner(int i) {
    if (i == _banner) return;
    _banner = i;
    notifyListeners();
  }

  // ---- Admin writes (delegate to the repository; live stream reflects them) ----

  /// Creates or updates a dish. No-op when running without a repository.
  Future<void> saveDish(String id, Dish dish) async {
    await _repo?.upsertDish(id, dish);
  }

  Future<void> deleteDish(String id) async {
    await _repo?.deleteDish(id);
  }

  Future<void> saveRestaurant(String id, Restaurant restaurant) async {
    await _repo?.upsertRestaurant(id, restaurant);
  }

  Future<void> deleteRestaurant(String id) async {
    await _repo?.deleteRestaurant(id);
  }

  @override
  void dispose() {
    _bannerTimer?.cancel();
    _dishSub?.cancel();
    _promoSub?.cancel();
    _restaurantSub?.cancel();
    super.dispose();
  }
}
