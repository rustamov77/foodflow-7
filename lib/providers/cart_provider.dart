import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models.dart';
import 'catalog_provider.dart';

/// Delivery speed / fee tier.
enum DeliveryOption { standard, express }

/// Outcome of [CartProvider.add].
enum AddResult { added, conflict }

/// Owns the cart lines, derives the price breakdown (subtotal / delivery /
/// service / total) using prices from [CatalogProvider], and persists itself.
class CartProvider extends ChangeNotifier {
  CartProvider(this._prefs, this._catalog) {
    _load();
    _deliveryOption = _loadDeliveryOption();
    _lastDishesVersion = _catalog.dishesVersion;
    _catalog.addListener(_onCatalogChanged);
    _pruneIfLoaded();
  }

  static const String _key = 'buttercup.cart';
  static const String _deliveryKey = 'buttercup.deliveryOption';
  static const String _restaurantKey = 'buttercup.cartRestaurant';
  final SharedPreferences? _prefs;
  final CatalogProvider _catalog;
  final List<CartLine> _cart = [];

  /// Restaurant the current cart belongs to (null when the cart is empty).
  String? _cartRestaurantId;

  int _lastDishesVersion = 0;
  DeliveryOption _deliveryOption = DeliveryOption.standard;

  /// Read-only view of the cart lines.
  List<CartLine> get lines => List.unmodifiable(_cart);
  bool get isEmpty => _cart.isEmpty;

  /// Restaurant the cart is currently locked to (null when empty).
  String? get restaurantId => _cartRestaurantId;

  DeliveryOption get deliveryOption => _deliveryOption;

  // Missing dishes contribute 0 (they're pruned once the catalog loads).
  double _priceOf(String id) => _catalog.dishByIdOrNull(id)?.price ?? 0;

  int get cartCount => _cart.fold(0, (a, c) => a + c.qty);
  double get subtotal => _cart.fold(0.0, (a, c) => a + _priceOf(c.id) * c.qty);

  double get delivery {
    if (subtotal <= 0) return 0;
    // Express is a flat $3.99; standard is free over $25, otherwise $2.99.
    return _deliveryOption == DeliveryOption.express ? 3.99 : (subtotal >= 25 ? 0 : 2.99);
  }

  double get service => subtotal * 0.05;
  double get total => subtotal + delivery + service;

  void setDeliveryOption(DeliveryOption option) {
    if (_deliveryOption == option) return;
    _deliveryOption = option;
    _prefs?.setString(_deliveryKey, option.name);
    notifyListeners();
  }

  DeliveryOption _loadDeliveryOption() {
    return _prefs?.getString(_deliveryKey) == 'express'
        ? DeliveryOption.express
        : DeliveryOption.standard;
  }

  /// Line total for a single cart entry.
  double lineTotal(CartLine line) => _priceOf(line.id) * line.qty;

  CartLine? _findLine(String id) {
    for (final c in _cart) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// Adds [amount] of dish [id] from [restaurantId]. Returns [AddResult.conflict]
  /// — without changing the cart — when the cart already holds items from a
  /// different restaurant; call [clearAndAdd] to replace them instead.
  AddResult add(String id, int amount, String restaurantId) {
    if (_cart.isNotEmpty &&
        _cartRestaurantId != null &&
        _cartRestaurantId != restaurantId) {
      return AddResult.conflict;
    }
    if (_cart.isEmpty) _cartRestaurantId = restaurantId;
    final existing = _findLine(id);
    if (existing != null) {
      existing.qty += amount;
    } else {
      _cart.add(CartLine(id, amount));
    }
    _save();
    notifyListeners();
    return AddResult.added;
  }

  /// Empties the cart and adds [id] from [restaurantId] — used to resolve a
  /// different-restaurant conflict.
  void clearAndAdd(String id, int amount, String restaurantId) {
    _cart
      ..clear()
      ..add(CartLine(id, amount));
    _cartRestaurantId = restaurantId;
    _save();
    notifyListeners();
  }

  void increment(String id) {
    final line = _findLine(id);
    if (line == null) return;
    line.qty++;
    _save();
    notifyListeners();
  }

  void decrement(String id) {
    final line = _findLine(id);
    if (line == null) return;
    line.qty--;
    if (line.qty <= 0) _cart.removeWhere((c) => c.id == id);
    if (_cart.isEmpty) _cartRestaurantId = null;
    _save();
    notifyListeners();
  }

  /// Empties the cart (e.g. after an order is placed).
  void clear() {
    if (_cart.isEmpty && _cartRestaurantId == null) return;
    _cart.clear();
    _cartRestaurantId = null;
    _save();
    notifyListeners();
  }

  /// Removes cart lines whose dish no longer exists in [catalog].
  void pruneMissing(CatalogProvider catalog) {
    final before = _cart.length;
    _cart.removeWhere((c) => catalog.dishByIdOrNull(c.id) == null);
    if (_cart.length != before) {
      if (_cart.isEmpty) _cartRestaurantId = null;
      _save();
      notifyListeners();
    }
  }

  // Prune only against an authoritative catalog (loaded, no error) so we don't
  // drop items while the catalog is still loading from Firestore.
  void _pruneIfLoaded() {
    if (_catalog.isLoadingDishes || _catalog.dishesError != null) return;
    pruneMissing(_catalog);
  }

  void _onCatalogChanged() {
    if (_catalog.dishesVersion == _lastDishesVersion) return;
    _lastDishesVersion = _catalog.dishesVersion;
    _pruneIfLoaded();
  }

  void _load() {
    final rid = _prefs?.getString(_restaurantKey);
    if (rid != null && rid.isNotEmpty) _cartRestaurantId = rid;
    final raw = _prefs?.getString(_key);
    if (raw == null) return;
    final decoded = jsonDecode(raw) as List<dynamic>;
    _cart
      ..clear()
      ..addAll(decoded.map((e) => CartLine.fromJson(e as Map<String, dynamic>)));
  }

  void _save() {
    _prefs?.setString(_key, jsonEncode(_cart.map((c) => c.toJson()).toList()));
    _prefs?.setString(_restaurantKey, _cartRestaurantId ?? '');
  }

  @override
  void dispose() {
    _catalog.removeListener(_onCatalogChanged);
    super.dispose();
  }
}
