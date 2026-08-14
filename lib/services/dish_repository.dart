import 'package:cloud_firestore/cloud_firestore.dart';
import '../models.dart';

/// Reads the live catalog from Firestore.
///
/// `watchDishes()` / `watchPromos()` expose realtime streams backed by
/// `snapshots()`, so the UI updates automatically whenever the `dishes` or
/// `promos` collections change.
class DishRepository {
  DishRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  static const String dishesCollection = 'dishes';
  static const String promosCollection = 'promos';
  static const String restaurantsCollection = 'restaurants';

  Stream<List<Dish>> watchDishes() {
    return _db
        .collection(dishesCollection)
        .snapshots()
        .map((snap) => snap.docs.map(Dish.fromFirestore).toList());
  }

  Stream<List<Promo>> watchPromos() {
    return _db
        .collection(promosCollection)
        .orderBy('order')
        .snapshots()
        .map((snap) => snap.docs.map(Promo.fromFirestore).toList());
  }

  /// A single restaurant's live doc (drives the restaurant-admin's My Restaurant
  /// page). Emits null when the doc doesn't exist.
  Stream<Restaurant?> watchRestaurant(String id) {
    return _db
        .collection(restaurantsCollection)
        .doc(id)
        .snapshots()
        .map((doc) => doc.exists ? Restaurant.fromFirestore(doc) : null);
  }

  Stream<List<Restaurant>> watchRestaurants() {
    // Sort client-side (not a server orderBy): a server orderBy('order') would
    // silently drop documents that lack the field — e.g. admin-created ones.
    return _db.collection(restaurantsCollection).snapshots().map((snap) {
      final docs = snap.docs.toList()
        ..sort((a, b) {
          final ao = (a.data()['order'] as num?) ?? 1 << 30;
          final bo = (b.data()['order'] as num?) ?? 1 << 30;
          return ao.compareTo(bo);
        });
      return docs.map(Restaurant.fromFirestore).toList();
    });
  }

  // ---- Admin writes (allowed only for the admin per firestore.rules) ----

  /// Creates or fully overwrites the dish document `id`.
  Future<void> upsertDish(String id, Dish dish) {
    return _db.collection(dishesCollection).doc(id).set(dish.toFirestore());
  }

  Future<void> deleteDish(String id) {
    return _db.collection(dishesCollection).doc(id).delete();
  }

  Future<void> upsertRestaurant(String id, Restaurant restaurant) {
    // Merge so an edit doesn't strip the `order` field (which drives sorting)
    // — toFirestore() doesn't include it.
    return _db
        .collection(restaurantsCollection)
        .doc(id)
        .set(restaurant.toFirestore(), SetOptions(merge: true));
  }

  Future<void> deleteRestaurant(String id) {
    return _db.collection(restaurantsCollection).doc(id).delete();
  }
}
