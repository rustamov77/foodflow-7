import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuth;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'firebase_options.dart';
import 'theme.dart';
import 'providers/auth_provider.dart';
import 'providers/catalog_provider.dart';
import 'providers/cart_provider.dart';
import 'providers/favorites_provider.dart';
import 'providers/locale_provider.dart';
import 'providers/location_provider.dart';
import 'providers/navigation_provider.dart';
import 'providers/orders_provider.dart';
import 'providers/payment_provider.dart';
import 'services/dish_repository.dart';
import 'services/order_repository.dart';
import 'widgets/bottom_nav.dart';
import 'screens/home_screen.dart';
import 'screens/cart_screen.dart';
import 'screens/checkout_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/history_screen.dart';
import 'screens/tracking_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialise Firebase before runApp. If it fails (e.g. no network) the app
  // still starts on bundled seed data with auth disabled.
  DishRepository? repository;
  OrderRepository? orderRepository;
  FirebaseAuth? auth;
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    repository = DishRepository();
    orderRepository = OrderRepository();
    auth = FirebaseAuth.instance;
  } catch (_) {
    // Firebase unavailable — fall back to seed data, no sign-in.
  }

  SharedPreferences? prefs;
  try {
    prefs = await SharedPreferences.getInstance();
  } catch (_) {
    prefs = null;
  }

  runApp(FoodFlowApp(
    prefs: prefs,
    dishRepository: repository,
    orderRepository: orderRepository,
    auth: auth,
  ));
}

class FoodFlowApp extends StatelessWidget {
  final SharedPreferences? prefs;

  /// Live catalog source. When null (tests / offline) the catalog uses the
  /// bundled seed data instead of streaming from Firestore.
  final DishRepository? dishRepository;

  /// Firebase auth. When null the [AuthProvider] is inert (tests / offline).
  final FirebaseAuth? auth;

  /// Live orders source. When null the [OrdersProvider] is inert.
  final OrderRepository? orderRepository;

  const FoodFlowApp({
    super.key,
    this.prefs,
    this.dishRepository,
    this.orderRepository,
    this.auth,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => CatalogProvider(repository: dishRepository)),
        ChangeNotifierProvider(create: (_) => FavoritesProvider(prefs)),
        ChangeNotifierProvider(create: (_) => LocationProvider(prefs)),
        ChangeNotifierProvider(create: (_) => LocaleProvider(prefs)),
        ChangeNotifierProvider(create: (_) => PaymentProvider(prefs)),
        ChangeNotifierProvider(create: (_) => AuthProvider(auth: auth)),
        ChangeNotifierProvider(create: (_) => OrdersProvider(orderRepository, auth)),
        // Cart needs catalog prices; catalog is registered above so read it here.
        ChangeNotifierProvider(
          create: (context) => CartProvider(prefs, context.read<CatalogProvider>()),
        ),
        ChangeNotifierProvider(create: (_) => NavigationProvider()),
      ],
      child: Consumer<LocaleProvider>(
        builder: (context, localeProvider, _) => MaterialApp(
          title: 'FoodFlow',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            scaffoldBackgroundColor: AppColors.screenBg,
            useMaterial3: true,
          ),
          locale: localeProvider.locale,
          supportedLocales: const [Locale('en'), Locale('ru')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const _Shell(),
        ),
      ),
    );
  }
}

/// Warm gradient backdrop with a centered phone mockup, mirroring the design.
class _Shell extends StatelessWidget {
  const _Shell();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(-0.45, -0.75),
            radius: 1.1,
            colors: [AppColors.bgTop, AppColors.bgBottom],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Target device frame size; shrink to fit small screens.
                const designW = 414.0;
                const designH = 872.0;
                final w = constraints.maxWidth.clamp(0.0, designW);
                final h = constraints.maxHeight.clamp(0.0, designH);
                final showBezel = constraints.maxWidth >= designW + 24 &&
                    constraints.maxHeight >= designH + 24;
                return _PhoneFrame(
                  width: w,
                  height: h,
                  showBezel: showBezel,
                  child: const _FramedNavigator(),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _PhoneFrame extends StatelessWidget {
  final double width;
  final double height;
  final bool showBezel;
  final Widget child;

  const _PhoneFrame({
    required this.width,
    required this.height,
    required this.showBezel,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    if (!showBezel) {
      // Fill the screen on real devices.
      return SizedBox(
        width: width,
        height: height,
        child: ColoredBox(color: AppColors.screenBg, child: child),
      );
    }
    return Container(
      width: width,
      height: height,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.frame,
        borderRadius: BorderRadius.circular(58),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF783C0A).withValues(alpha: 0.55),
            blurRadius: 90,
            spreadRadius: -22,
            offset: const Offset(0, 44),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(46),
        child: ColoredBox(color: AppColors.screenBg, child: child),
      ),
    );
  }
}

/// A Navigator scoped to the phone frame, so the dish-detail route (and its
/// Hero flight) stays inside the mockup instead of covering the whole window.
class _FramedNavigator extends StatefulWidget {
  const _FramedNavigator();

  @override
  State<_FramedNavigator> createState() => _FramedNavigatorState();
}

class _FramedNavigatorState extends State<_FramedNavigator> {
  final HeroController _heroController = HeroController();

  @override
  Widget build(BuildContext context) {
    return HeroControllerScope(
      controller: _heroController,
      child: Navigator(
        onGenerateRoute: (settings) => PageRouteBuilder<void>(
          settings: settings,
          pageBuilder: (_, _, _) => const _RootScreens(),
        ),
      ),
    );
  }
}

class _RootScreens extends StatelessWidget {
  const _RootScreens();

  @override
  Widget build(BuildContext context) {
    // Only rebuild when the active screen or nav visibility changes — cart,
    // catalog and favourites updates don't churn the whole shell.
    final screen = context.select<NavigationProvider, Screen>((n) => n.screen);
    final showNav = context.select<NavigationProvider, bool>((n) => n.showNav);

    final Widget child = switch (screen) {
      Screen.home => const HomeScreen(),
      Screen.cart => const CartScreen(),
      Screen.checkout => const CheckoutScreen(),
      Screen.tracking => const TrackingScreen(),
      Screen.profile => const ProfileScreen(),
      Screen.history => const HistoryScreen(),
    };

    return Stack(
      children: [
        Positioned.fill(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: KeyedSubtree(key: ValueKey(screen), child: child),
          ),
        ),
        if (showNav)
          const Positioned(left: 0, right: 0, bottom: 0, child: BottomNav()),
      ],
    );
  }
}
