import 'package:cloud_firestore/cloud_firestore.dart';
import '../models.dart';

/// Reads/writes customer orders in the `orders` collection.
class OrderRepository {
  OrderRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  static const String ordersCollection = 'orders';

  CollectionReference<Map<String, dynamic>> get _col => _db.collection(ordersCollection);

  /// Creates a new order (`status: 'placed'`) owned by [userId]. Returns its id.
  Future<String> createOrder(OrderModel draft, {required String userId}) async {
    final ref = await _col.add({
      ...draft.toFirestore(),
      'status': 'placed',
      'userId': userId,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  /// Realtime snapshot of a single order (drives the tracking screen).
  Stream<OrderModel> watchOrder(String id) {
    return _col.doc(id).snapshots().map(OrderModel.fromFirestore);
  }

  /// A user's own orders (history). Sorted client-side to avoid a composite
  /// index on (userId, createdAt).
  Stream<List<OrderModel>> watchUserOrders(String userId) {
    return _col.where('userId', isEqualTo: userId).snapshots().map((snap) {
      final list = snap.docs.map(OrderModel.fromFirestore).toList();
      list.sort((a, b) => (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
      return list;
    });
  }

  /// All orders, newest first (super-admin management).
  Stream<List<OrderModel>> watchAllOrders() {
    return _col
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(OrderModel.fromFirestore).toList());
  }

  /// Orders for one restaurant (restaurant-admin). Sorted client-side to avoid
  /// a composite index on (restaurantId, createdAt).
  Stream<List<OrderModel>> watchOrdersByRestaurant(String restaurantId) {
    return _col.where('restaurantId', isEqualTo: restaurantId).snapshots().map((snap) {
      final list = snap.docs.map(OrderModel.fromFirestore).toList();
      list.sort((a, b) => (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
      return list;
    });
  }

  /// Admin-only status change.
  Future<void> updateStatus(String orderId, String status) {
    return _col.doc(orderId).update({'status': status});
  }

  /// Moves an order's payment lifecycle forward ('pending' → 'paid'/'failed').
  /// In production this would be driven server-side by the Payme/Click callback,
  /// not the client; here the owner does it (allowed by the Firestore rules for
  /// pending→paid / pending→failed only). See payment_gateway_service.dart.
  Future<void> updatePaymentStatus(String orderId, String paymentStatus) {
    return _col.doc(orderId).update({'paymentStatus': paymentStatus});
  }

  /// Customer cancels their own order. Rules only allow this while the order is
  /// still 'placed'.
  Future<void> cancelOrder(String orderId) {
    return _col.doc(orderId).update({'status': kOrderCancelled});
  }
}
