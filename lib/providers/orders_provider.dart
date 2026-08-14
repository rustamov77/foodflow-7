import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart' show GeoPoint;
import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuth;
import 'package:flutter/foundation.dart';
import '../models.dart';
import '../services/order_repository.dart';

/// Owns order placement, the active (tracked) order, and exposes order streams
/// for the history + admin screens.
///
/// Orders are scoped to the current user's [FirebaseAuth] uid (customers are
/// anonymous). When [_repo] is null (tests / offline) the provider is inert.
class OrdersProvider extends ChangeNotifier {
  OrdersProvider(this._repo, this._auth);

  final OrderRepository? _repo;
  final FirebaseAuth? _auth;

  String? _activeOrderId;
  OrderModel? _activeOrder;
  StreamSubscription<OrderModel>? _activeSub;

  OrderModel? get activeOrder => _activeOrder;
  bool get hasActiveOrder => _activeOrderId != null;

  /// Tracking timeline step derived from the live order status.
  int get trackStep => _activeOrder?.step ?? 0;

  /// Creates the order in Firestore (scoped to the current uid) and tracks it.
  /// Returns the new order id (or null when the repo/auth is unavailable) so the
  /// caller can drive a payment flow against it.
  Future<String?> placeOrder({
    required List<OrderItem> items,
    required double total,
    required String address,
    double? lat,
    double? lng,
    String paymentMethod = '',
    String paymentProvider = 'cash',
    String paymentStatus = kPaymentPending,
    String customerName = '',
    String restaurantId = '',
    String restaurantName = '',
  }) async {
    if (_repo == null) return null;
    // Ensure we have a uid (sign in anonymously on the fly if needed).
    final uid =
        _auth?.currentUser?.uid ?? (await _auth?.signInAnonymously())?.user?.uid;
    if (uid == null) return null;

    final draft = OrderModel(
      id: '',
      items: items,
      total: total,
      status: 'placed',
      createdAt: null,
      address: address,
      location: (lat != null && lng != null) ? GeoPoint(lat, lng) : null,
      paymentMethod: paymentMethod,
      paymentProvider: paymentProvider,
      paymentStatus: paymentStatus,
      customerName: customerName,
      restaurantId: restaurantId,
      restaurantName: restaurantName,
    );
    final id = await _repo.createOrder(draft, userId: uid);
    openOrder(id);
    return id;
  }

  /// Moves an order's payment status forward ('pending' → 'paid'/'failed').
  Future<void> updatePaymentStatus(String orderId, String paymentStatus) async {
    await _repo?.updatePaymentStatus(orderId, paymentStatus);
  }

  /// Subscribes to an existing order's snapshot (used by history taps too).
  void openOrder(String id) {
    _activeOrderId = id;
    _activeOrder = null;
    _activeSub?.cancel();
    _activeSub = _repo?.watchOrder(id).listen(
      (order) {
        _activeOrder = order;
        notifyListeners();
      },
      onError: (_) {},
    );
    notifyListeners();
  }

  /// The current user's orders (history). Pass the uid from AuthProvider.
  Stream<List<OrderModel>> watchUserOrders(String? uid) {
    if (_repo == null || uid == null) return Stream<List<OrderModel>>.value(const []);
    return _repo.watchUserOrders(uid);
  }

  /// All orders (admin only per rules).
  Stream<List<OrderModel>> watchAllOrders() =>
      _repo?.watchAllOrders() ?? Stream<List<OrderModel>>.value(const []);

  Future<void> updateStatus(String orderId, String status) async {
    await _repo?.updateStatus(orderId, status);
  }

  /// Cancels [orderId]. Only meaningful while the order is still 'placed'
  /// (enforced by Firestore rules). Safe to call on the active order.
  Future<void> cancelOrder(String orderId) async {
    await _repo?.cancelOrder(orderId);
  }

  /// Cancels the currently-tracked order, if any.
  Future<void> cancelActiveOrder() async {
    final id = _activeOrderId;
    if (id == null) return;
    await cancelOrder(id);
  }

  @override
  void dispose() {
    _activeSub?.cancel();
    super.dispose();
  }
}
