import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/cart_provider.dart';
import '../providers/navigation_provider.dart';
import '../theme.dart';
import 'cart_badge.dart';
import 'fly_to_cart.dart';
import 'pressable.dart';

/// A round white cart button (🛒 + count badge) floating at the bottom of the
/// menu screens (restaurant / dish detail). It registers itself as the
/// top-priority [flyToCart] target while mounted, so "add to cart" emojis fly
/// down into it.
///
/// The icon gives a little scale bump whenever the cart count grows, so a
/// freshly-flown item feels caught. Tapping it leaves the pushed menu route(s)
/// and switches to the cart tab.
class FloatingCartButton extends StatefulWidget {
  const FloatingCartButton({super.key});

  @override
  State<FloatingCartButton> createState() => _FloatingCartButtonState();
}

class _FloatingCartButtonState extends State<FloatingCartButton>
    with SingleTickerProviderStateMixin {
  /// The fly-to-cart landing target (placed on the icon circle).
  final GlobalKey _iconKey = GlobalKey();

  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 340),
  );

  int? _lastCount;

  @override
  void initState() {
    super.initState();
    registerFlyTarget(_iconKey);
  }

  @override
  void dispose() {
    unregisterFlyTarget(_iconKey);
    _pulse.dispose();
    super.dispose();
  }

  /// Bump the icon when the count increases (i.e. an item just landed).
  void _onCount(int count) {
    if (_lastCount != null && count > _lastCount!) {
      // Defer to after this build to avoid mutating animation state mid-build.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _pulse.forward(from: 0);
      });
    }
    _lastCount = count;
  }

  void _goToCart() {
    final nav = context.read<NavigationProvider>();
    // The menu screens are pushed routes on the framed navigator; drop back to
    // the root shell first, then switch it to the cart tab.
    Navigator.of(context).popUntil((r) => r.isFirst);
    nav.go(Screen.cart);
  }

  @override
  Widget build(BuildContext context) {
    final count = context.select<CartProvider, int>((c) => c.cartCount);
    _onCount(count);

    return PressableScale(
      onTap: _goToCart,
      child: AnimatedBuilder(
        animation: _pulse,
        // sin(pi·t): 0→1→0 over the tween, so scale bumps up and settles back.
        builder: (_, child) => Transform.scale(
          scale: 1 + 0.16 * sin(pi * _pulse.value),
          child: child,
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            KeyedSubtree(
              key: _iconKey,
              child: Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.94),
                  shape: BoxShape.circle,
                  boxShadow: softShadow(blur: 18, y: 8, opacity: 0.14),
                ),
                alignment: Alignment.center,
                child: const Text('🛒', style: TextStyle(fontSize: 20)),
              ),
            ),
            const Positioned(top: -3, right: -4, child: CartBadge()),
          ],
        ),
      ),
    );
  }
}
