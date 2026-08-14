import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuth;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'providers/locale_provider.dart';
import 'services/admin_repository.dart';
import 'services/dish_repository.dart';
import 'services/order_repository.dart';
import 'admin/admin_app.dart';

/// Separate web entry point for the FoodFlow admin panel.
/// Build with: flutter build web -t lib/admin_main.dart -o build/admin
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  SharedPreferences? prefs;
  try {
    prefs = await SharedPreferences.getInstance();
  } catch (_) {
    prefs = null;
  }

  final adminRepository = AdminRepository();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthProvider(
            auth: FirebaseAuth.instance,
            adminRepository: adminRepository,
            anonymousFallback: false,
          ),
        ),
        ChangeNotifierProvider(create: (_) => LocaleProvider(prefs)),
        Provider<AdminRepository>.value(value: adminRepository),
        Provider<DishRepository>(create: (_) => DishRepository()),
        Provider<OrderRepository>(create: (_) => OrderRepository()),
      ],
      child: const AdminApp(),
    ),
  );
}
