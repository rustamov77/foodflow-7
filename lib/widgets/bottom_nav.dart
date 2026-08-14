import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/locale_provider.dart';
import '../providers/navigation_provider.dart';
import '../theme.dart';
import 'cart_badge.dart';
import 'fly_to_cart.dart';

class BottomNav extends StatelessWidget {
  const BottomNav({super.key});

  @override
  Widget build(BuildContext context) {
    final nav = context.read<NavigationProvider>();
    final t = context.watch<LocaleProvider>().t;
    // Rebuild the bar only when the active screen changes (for highlighting).
    final screen = context.select<NavigationProvider, Screen>((n) => n.screen);

    final items = <_NavItem>[
      _NavItem('🏠', t.navHome, active: screen == Screen.home, onTap: () => nav.go(Screen.home)),
      _NavItem('🧾', t.navOrders,
          active: screen == Screen.history || screen == Screen.tracking,
          onTap: () => nav.openHistory()),
      _NavItem('🛒', t.navCart,
          active: screen == Screen.cart, onTap: () => nav.go(Screen.cart), isCart: true),
      _NavItem('👤', t.navProfile,
          active: screen == Screen.profile, onTap: () => nav.go(Screen.profile)),
    ];

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        boxShadow: [
          BoxShadow(
            color: Color(0x1F7C500F),
            blurRadius: 26,
            offset: Offset(0, -8),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 11, 16, 18),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [for (final n in items) _NavButton(n)],
      ),
    );
  }
}

class _NavItem {
  final String icon;
  final String label;
  final bool active;
  final VoidCallback onTap;
  final bool isCart;
  _NavItem(this.icon, this.label,
      {required this.active, required this.onTap, this.isCart = false});
}

class _NavButton extends StatelessWidget {
  final _NavItem item;
  const _NavButton(this.item);

  @override
  Widget build(BuildContext context) {
    final color = item.active ? AppColors.primary : AppColors.textFaint;
    return GestureDetector(
      onTap: item.onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        decoration: BoxDecoration(
          color: item.active ? AppColors.primary.withValues(alpha: 0.10) : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Opacity(
                  opacity: item.active ? 1 : 0.65,
                  child: Text(item.icon,
                      key: item.isCart ? cartIconKey : null, style: const TextStyle(fontSize: 22)),
                ),
                const SizedBox(height: 3),
                Text(item.label, style: nunito(size: 10, weight: FontWeight.w800, color: color)),
              ],
            ),
            if (item.isCart) const Positioned(top: -1, right: -2, child: CartBadge()),
          ],
        ),
      ),
    );
  }
}
