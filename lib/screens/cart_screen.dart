import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../l10n/app_text.dart';
import '../models.dart';
import '../providers/catalog_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/locale_provider.dart';
import '../providers/navigation_provider.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/pressable.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final nav = context.read<NavigationProvider>();
    final t = context.watch<LocaleProvider>().t;

    return ListView(
      padding: const EdgeInsets.only(bottom: 104),
      children: [
        const SizedBox(height: 12),
        HeaderBar(title: '${t.yourCart} 🛒', onBack: () => nav.go(Screen.home)),
        if (cart.isEmpty) _empty(nav, t) else ..._filled(cart, nav, t),
      ],
    );
  }

  List<Widget> _filled(CartProvider cart, NavigationProvider nav, AppText t) {
    return [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22),
        child: Column(
          children: [
            for (final line in cart.lines)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _CartItem(id: line.id, qty: line.qty),
              ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(22, 8, 22, 0),
        child: SoftCard(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
          child: _summary(cart, t),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 0),
        child: PressableScale(
          onTap: () => nav.go(Screen.checkout),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.green,
              borderRadius: BorderRadius.circular(999),
              boxShadow: [
                BoxShadow(
                  color: AppColors.green.withValues(alpha: 0.36),
                  blurRadius: 30,
                  offset: const Offset(0, 16),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: Text('${t.goToCheckout} →',
                style: baloo(size: 18, weight: FontWeight.w800, color: Colors.white)),
          ),
        ),
      ),
    ];
  }

  Widget _summary(CartProvider cart, AppText t) {
    return Column(
      children: [
        _row(t.subtotal, money(cart.subtotal)),
        const SizedBox(height: 11),
        _row('🛵 ${t.delivery}', cart.delivery == 0 ? t.free : money(cart.delivery),
            valueColor: AppColors.green, valueBold: true),
        const SizedBox(height: 11),
        _row(t.serviceFee, money(cart.service)),
        Container(height: 1, margin: const EdgeInsets.symmetric(vertical: 15), color: AppColors.divider),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(t.total, style: baloo(size: 18, weight: FontWeight.w800)),
            Text(money(cart.total),
                style: baloo(size: 22, weight: FontWeight.w800, color: AppColors.primary)),
          ],
        ),
      ],
    );
  }

  Widget _row(String label, String value, {Color? valueColor, bool valueBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: nunito(size: 14, weight: FontWeight.w700, color: AppColors.textBody)),
        Text(value,
            style: nunito(
                size: 14,
                weight: valueBold ? FontWeight.w800 : FontWeight.w700,
                color: valueColor ?? AppColors.textBody)),
      ],
    );
  }

  Widget _empty(NavigationProvider nav, AppText t) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(30, 70, 30, 30),
      child: Column(
        children: [
          const FloatingEmoji('🛒', size: 78),
          const SizedBox(height: 10),
          Text(t.cartEmpty, style: baloo(size: 22, weight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(t.cartEmptyHint,
              textAlign: TextAlign.center,
              style: nunito(size: 14, weight: FontWeight.w600, color: AppColors.textMuted)),
          const SizedBox(height: 20),
          PressableScale(
            onTap: () => nav.go(Screen.home),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 13),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(999),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.34),
                    blurRadius: 24,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Text(t.browseMenu,
                  style: baloo(size: 15, weight: FontWeight.w700, color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }
}

class _CartItem extends StatelessWidget {
  final String id;
  final int qty;
  const _CartItem({required this.id, required this.qty});

  @override
  Widget build(BuildContext context) {
    final dish = context.read<CatalogProvider>().dishById(id);
    final cart = context.read<CartProvider>();
    return SoftCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Container(
            width: 74,
            height: 74,
            decoration: BoxDecoration(
              color: dish.color,
              borderRadius: BorderRadius.circular(20),
            ),
            alignment: Alignment.center,
            child: Text(dish.emoji, style: const TextStyle(fontSize: 38)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(dish.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: baloo(size: 16, weight: FontWeight.w700, height: 1.1)),
                const SizedBox(height: 4),
                Text(money(dish.price * qty),
                    style: baloo(size: 16, weight: FontWeight.w800, color: AppColors.primary)),
              ],
            ),
          ),
          Row(
            children: [
              StepperButton(
                glyph: '−',
                size: 32,
                fontSize: 21,
                background: AppColors.peach,
                color: AppColors.primary,
                onTap: () => cart.decrement(id),
              ),
              SizedBox(
                width: 30,
                child: Text('$qty',
                    textAlign: TextAlign.center,
                    style: baloo(size: 16, weight: FontWeight.w800)),
              ),
              StepperButton(
                glyph: '+',
                size: 32,
                fontSize: 21,
                background: AppColors.primary,
                color: Colors.white,
                onTap: () => cart.increment(id),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
