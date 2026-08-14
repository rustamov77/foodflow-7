import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import '../l10n/app_text.dart';
import '../providers/auth_provider.dart';
import '../providers/locale_provider.dart';
import '../services/dish_repository.dart';
import '../models.dart';
import '../services/seed_service.dart';
import '../theme.dart';
import 'admin_admins_page.dart';
import 'admin_dishes_page.dart';
import 'admin_orders_page.dart';
import 'admin_restaurants_page.dart';

class AdminApp extends StatelessWidget {
  const AdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();
    return MaterialApp(
      title: 'FoodFlow Admin',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: AppColors.screenBg,
        colorSchemeSeed: AppColors.primary,
        useMaterial3: true,
      ),
      locale: locale.locale,
      supportedLocales: const [Locale('en'), Locale('ru')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const _AdminGate(),
    );
  }
}

/// Compact EN | RU segmented toggle used across the admin panel.
class LangToggle extends StatelessWidget {
  const LangToggle({super.key});

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.screenBg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _seg(locale, AppLang.en, 'EN'),
          _seg(locale, AppLang.ru, 'RU'),
        ],
      ),
    );
  }

  Widget _seg(LocaleProvider locale, AppLang lang, String label) {
    final selected = locale.lang == lang;
    return GestureDetector(
      onTap: () => locale.setLang(lang),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(label,
            style: nunito(
                size: 13,
                weight: FontWeight.w800,
                color: selected ? Colors.white : AppColors.textMuted)),
      ),
    );
  }
}

class _AdminGate extends StatelessWidget {
  const _AdminGate();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (!auth.isSignedIn) return const AdminLoginPage();
    if (!auth.roleLoaded) return const _RoleLoadingPage();
    if (!auth.isAnyAdmin) return const _NoAccessPage();
    if (!auth.emailVerified) return const AdminVerifyPage();
    return const AdminDashboard();
  }
}

/// Shown briefly after sign-in while the admin role is fetched.
class _RoleLoadingPage extends StatelessWidget {
  const _RoleLoadingPage();

  @override
  Widget build(BuildContext context) {
    return const _CenteredCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: AppColors.primary),
          SizedBox(height: 16),
          Text('Checking access…'),
        ],
      ),
    );
  }
}

/// Signed in but the account has no admin role.
class _NoAccessPage extends StatelessWidget {
  const _NoAccessPage();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return _CenteredCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('🔒', style: TextStyle(fontSize: 42), textAlign: TextAlign.center),
          const SizedBox(height: 10),
          Text('No admin access for this account',
              textAlign: TextAlign.center, style: baloo(size: 20, weight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(auth.user?.email ?? '',
              textAlign: TextAlign.center,
              style: nunito(size: 13, weight: FontWeight.w600, color: AppColors.textMuted)),
          const SizedBox(height: 20),
          AdminButton(label: 'Sign out', color: AppColors.primary, onTap: auth.signOut),
        ],
      ),
    );
  }
}

/// Shared centered card scaffold for the auth pages.
class _CenteredCard extends StatelessWidget {
  final Widget child;
  const _CenteredCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Container(
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: softShadow(blur: 40, y: 20, opacity: 0.12),
                    ),
                    child: child,
                  ),
                ),
              ),
            ),
            const Positioned(top: 12, right: 16, child: LangToggle()),
          ],
        ),
      ),
    );
  }
}

class AdminLoginPage extends StatefulWidget {
  const AdminLoginPage({super.key});

  @override
  State<AdminLoginPage> createState() => _AdminLoginPageState();
}

class _AdminLoginPageState extends State<AdminLoginPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final t = context.watch<LocaleProvider>().t;
    return _CenteredCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('🧈', style: TextStyle(fontSize: 46), textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text('FoodFlow Admin', textAlign: TextAlign.center, style: baloo(size: 24, weight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(t.adminSignInSubtitle,
              textAlign: TextAlign.center,
              style: nunito(size: 13, weight: FontWeight.w600, color: AppColors.textMuted)),
          const SizedBox(height: 22),
          AdminField(controller: _email, hint: t.email, keyboardType: TextInputType.emailAddress),
          const SizedBox(height: 12),
          AdminField(
            controller: _password,
            hint: t.password,
            obscure: true,
            onSubmitted: (_) => auth.signIn(_email.text, _password.text),
          ),
          if (auth.error != null) ...[
            const SizedBox(height: 12),
            Text(auth.error!, style: nunito(size: 13, weight: FontWeight.w700, color: AppColors.primary)),
          ],
          const SizedBox(height: 20),
          AdminButton(
            label: t.signIn,
            busy: auth.busy,
            onTap: () => auth.signIn(_email.text, _password.text),
          ),
        ],
      ),
    );
  }
}

class AdminVerifyPage extends StatelessWidget {
  const AdminVerifyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final t = context.watch<LocaleProvider>().t;
    return _CenteredCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('✉️', style: TextStyle(fontSize: 42), textAlign: TextAlign.center),
          const SizedBox(height: 10),
          Text(t.adminVerifyTitle, textAlign: TextAlign.center, style: baloo(size: 22, weight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text('${auth.user?.email ?? ''}\n${t.adminVerifyHint}',
              textAlign: TextAlign.center,
              style: nunito(size: 13, weight: FontWeight.w600, color: AppColors.textMuted)),
          const SizedBox(height: 20),
          AdminButton(
            label: t.adminSendVerification,
            color: AppColors.amber,
            onTap: () async {
              final messenger = ScaffoldMessenger.of(context);
              final ok = await auth.sendVerificationEmail();
              messenger.showSnackBar(SnackBar(
                  content: Text(ok ? t.adminVerificationSent : (auth.error ?? t.adminCouldNotSend))));
            },
          ),
          const SizedBox(height: 10),
          AdminButton(label: t.adminIveVerified, onTap: auth.refreshUser),
          const SizedBox(height: 10),
          TextButton(onPressed: auth.signOut, child: Text(t.adminSignOut)),
        ],
      ),
    );
  }
}

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int _index = 0;
  bool _seeding = false;

  // Cached restaurant-name stream for the AppBar title (restaurant-admin), so a
  // rebuild doesn't re-subscribe and flicker the title.
  Stream<Restaurant?>? _titleStream;
  String? _titleRid;

  Future<void> _seedDemo() async {
    final t = context.read<LocaleProvider>().t;
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t.adminSeedData, style: baloo(size: 18, weight: FontWeight.w800)),
        content: Text(t.adminSeedConfirm,
            style: nunito(size: 14, weight: FontWeight.w600, color: AppColors.textBody, height: 1.4)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t.adminCancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.green),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(t.adminSeedData),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _seeding = true);
    try {
      await SeedService().seedCatalog();
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text(t.adminSeedDone)));
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(SnackBar(content: Text('${t.adminSeedFailed}: $e')));
    } finally {
      if (mounted) setState(() => _seeding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final t = context.watch<LocaleProvider>().t;
    final wide = MediaQuery.sizeOf(context).width >= 700;
    final isSuper = auth.isSuperAdmin;
    final rid = auth.adminRestaurantId;

    // A restaurant-admin with no restaurant assigned is misconfigured.
    if (!isSuper && (rid == null || rid.isEmpty)) return const _NoAccessPage();

    // Keys include the scope so a live role/restaurant change remounts the
    // scoped pages (and their cached streams) instead of reusing stale State.
    final tabs = isSuper
        ? <_AdminTab>[
            _AdminTab(Icons.storefront_outlined, t.adminRestaurants, const AdminRestaurantsPage()),
            _AdminTab(Icons.restaurant_menu, t.adminDishes,
                const AdminDishesPage(key: ValueKey('dishes-all'))),
            _AdminTab(Icons.receipt_long, t.adminOrders,
                const AdminOrdersPage(key: ValueKey('orders-all'))),
            _AdminTab(Icons.admin_panel_settings_outlined, 'Admins', const AdminsPage()),
          ]
        : <_AdminTab>[
            _AdminTab(Icons.storefront_outlined, 'My Restaurant',
                AdminMyRestaurantPage(key: ValueKey('my-$rid'), restaurantId: rid!)),
            _AdminTab(Icons.restaurant_menu, t.adminDishes,
                AdminDishesPage(key: ValueKey('dishes-$rid'), restaurantId: rid)),
            _AdminTab(Icons.receipt_long, t.adminOrders,
                AdminOrdersPage(key: ValueKey('orders-$rid'), restaurantId: rid)),
          ];
    final index = _index.clamp(0, tabs.length - 1);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: _title(context, isSuper, rid),
        actions: [
          // Hide the email on narrow screens to keep the AppBar tidy.
          if (wide)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Center(
                child: Text(auth.user?.email ?? '',
                    style: nunito(size: 13, weight: FontWeight.w700, color: AppColors.textMuted)),
              ),
            ),
          // Seeding overwrites the whole catalog — super-admin only.
          if (isSuper) ...[
            IconButton(
              onPressed: _seeding ? null : _seedDemo,
              icon: _seeding
                  ? const SizedBox(
                      width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.cloud_upload_outlined),
              tooltip: t.adminSeedData,
            ),
            const SizedBox(width: 4),
          ],
          const Center(child: LangToggle()),
          const SizedBox(width: 8),
          IconButton(
            onPressed: auth.signOut,
            icon: const Icon(Icons.logout),
            tooltip: t.adminSignOut,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: wide
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: index,
                  onDestinationSelected: (i) => setState(() => _index = i),
                  labelType: NavigationRailLabelType.all,
                  backgroundColor: Colors.white,
                  indicatorColor: AppColors.primary.withValues(alpha: 0.12),
                  destinations: [
                    for (final tab in tabs)
                      NavigationRailDestination(icon: Icon(tab.icon), label: Text(tab.label)),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(child: tabs[index].page),
              ],
            )
          : tabs[index].page,
      // On narrow screens use a bottom NavigationBar instead of the side rail.
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: index,
              onDestinationSelected: (i) => setState(() => _index = i),
              backgroundColor: Colors.white,
              indicatorColor: AppColors.primary.withValues(alpha: 0.12),
              destinations: [
                for (final tab in tabs)
                  NavigationDestination(icon: Icon(tab.icon), label: tab.label),
              ],
            ),
    );
  }

  /// AppBar title: "FoodFlow Admin" for super, the restaurant's name for a
  /// restaurant-admin.
  Widget _title(BuildContext context, bool isSuper, String? rid) {
    if (isSuper || rid == null) {
      return Row(children: [
        const Text('🧈  ', style: TextStyle(fontSize: 20)),
        Text('FoodFlow Admin', style: baloo(size: 20, weight: FontWeight.w800)),
      ]);
    }
    if (_titleRid != rid) {
      _titleRid = rid;
      _titleStream = context.read<DishRepository>().watchRestaurant(rid);
    }
    return StreamBuilder<Restaurant?>(
      stream: _titleStream,
      builder: (_, snap) => Row(children: [
        const Text('🧈  ', style: TextStyle(fontSize: 20)),
        Flexible(
          child: Text(snap.data?.name ?? 'FoodFlow Admin',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: baloo(size: 20, weight: FontWeight.w800)),
        ),
      ]),
    );
  }
}

/// A dashboard tab: nav destination + its page.
class _AdminTab {
  final IconData icon;
  final String label;
  final Widget page;
  const _AdminTab(this.icon, this.label, this.page);
}

// ---- Shared web widgets ----

class AdminField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final bool obscure;
  final TextInputType? keyboardType;
  final int maxLines;
  final bool enabled;
  final ValueChanged<String>? onSubmitted;

  const AdminField({
    super.key,
    required this.controller,
    required this.hint,
    this.obscure = false,
    this.keyboardType,
    this.maxLines = 1,
    this.enabled = true,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      maxLines: maxLines,
      enabled: enabled,
      onSubmitted: onSubmitted,
      cursorColor: AppColors.primary,
      style: nunito(size: 15, weight: FontWeight.w700, color: AppColors.textDark),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: nunito(size: 15, weight: FontWeight.w600, color: AppColors.textFaint),
        filled: true,
        fillColor: AppColors.screenBg,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
        ),
      ),
    );
  }
}

class AdminButton extends StatelessWidget {
  final String label;
  final Color color;
  final bool busy;
  final VoidCallback onTap;
  const AdminButton({
    super.key,
    required this.label,
    required this.onTap,
    this.color = AppColors.green,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: FilledButton(
        onPressed: busy ? null : onTap,
        style: FilledButton.styleFrom(
          backgroundColor: color,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        ),
        child: busy
            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
            : Text(label, style: baloo(size: 16, weight: FontWeight.w800, color: Colors.white)),
      ),
    );
  }
}
