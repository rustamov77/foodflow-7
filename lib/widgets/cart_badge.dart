import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/cart_provider.dart';
import '../theme.dart';

/// Cart count badge — a red pill with the item count, white-outlined. Shared by
/// the bottom-nav cart icon and the top cart button so the two stay identical.
///
/// Isolated so it repaints only when [CartProvider.cartCount] changes (via
/// `select`), and pops each time the count changes (the [ValueKey] resets the
/// tween). Renders nothing while the cart is empty.
class CartBadge extends StatelessWidget {
  const CartBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final count = context.select<CartProvider, int>((c) => c.cartCount);
    if (count <= 0) return const SizedBox.shrink();
    return TweenAnimationBuilder<double>(
      key: ValueKey(count),
      tween: Tween(begin: 0.5, end: 1.0),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutBack,
      builder: (_, s, child) => Transform.scale(scale: s, child: child),
      child: Container(
        constraints: const BoxConstraints(minWidth: 18),
        height: 18,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Colors.white, width: 2),
        ),
        alignment: Alignment.center,
        child: Text('$count',
            style: nunito(size: 10, weight: FontWeight.w900, color: Colors.white)),
      ),
    );
  }
}
