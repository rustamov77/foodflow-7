import 'package:cloud_firestore/cloud_firestore.dart';
import '../providers/catalog_provider.dart';
import 'dish_repository.dart';

/// One-time helper that uploads the bundled seed catalog into Firestore.
/// Intended to be triggered from the in-app debug button.
///
/// Writes require admin privileges under the production security rules, so run
/// this while writes are permitted (see README / firestore.rules notes).
class SeedService {
  SeedService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  Future<void> seedCatalog() async {
    final batch = _db.batch();

    final dishes = _db.collection(DishRepository.dishesCollection);
    for (var i = 0; i < CatalogProvider.seedDishes.length; i++) {
      final dish = CatalogProvider.seedDishes[i];
      batch.set(dishes.doc(dish.id), dish.toFirestore(order: i));
    }

    final promos = _db.collection(DishRepository.promosCollection);
    for (var i = 0; i < CatalogProvider.seedPromos.length; i++) {
      final promo = CatalogProvider.seedPromos[i];
      batch.set(promos.doc('promo_$i'), promo.toFirestore(order: i));
    }

    final restaurants = _db.collection(DishRepository.restaurantsCollection);
    for (var i = 0; i < CatalogProvider.seedRestaurants.length; i++) {
      final restaurant = CatalogProvider.seedRestaurants[i];
      batch.set(restaurants.doc(restaurant.id), restaurant.toFirestore(order: i));
    }

    await batch.commit();
  }
}
