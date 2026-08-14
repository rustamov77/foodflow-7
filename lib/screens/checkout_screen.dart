import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../l10n/app_text.dart';
import '../models.dart';
import '../providers/auth_provider.dart';
import '../providers/catalog_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/locale_provider.dart';
import '../providers/location_provider.dart';
import '../providers/navigation_provider.dart';
import '../providers/orders_provider.dart';
import '../providers/payment_provider.dart';
import '../secrets.dart';
import '../services/payment_gateway_service.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/pressable.dart';
import 'map_screen.dart';
import 'payment_methods_screen.dart';

const String kDeliveryAddress = 'Home · 24 Maple St, Apt 4B';

class CheckoutScreen extends StatelessWidget {
  const CheckoutScreen({super.key});

  Future<void> _pickAddress(BuildContext context, LocationProvider loc) async {
    final initial = loc.hasLocation ? LatLng(loc.lat!, loc.lng!) : null;
    final result = await Navigator.of(context).push<MapPickResult>(
      MaterialPageRoute(builder: (_) => MapScreen(initial: initial)),
    );
    if (result != null) {
      loc.setManual(
        lat: result.location.latitude,
        lng: result.location.longitude,
        address: result.address,
      );
    }
  }

  Future<void> _placeOrder(BuildContext context) async {
    final cart = context.read<CartProvider>();
    final catalog = context.read<CatalogProvider>();
    final orders = context.read<OrdersProvider>();
    final nav = context.read<NavigationProvider>();
    final loc = context.read<LocationProvider>();
    final payment = context.read<PaymentProvider>();
    final auth = context.read<AuthProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final t = context.read<LocaleProvider>().t;

    if (cart.isEmpty) return;

    // Skip cart lines whose dish no longer exists in the catalog.
    final items = <OrderItem>[];
    for (final line in cart.lines) {
      final d = catalog.dishByIdOrNull(line.id);
      if (d == null) continue;
      items.add(OrderItem(
        id: d.id,
        name: d.name,
        emoji: d.emoji,
        qty: line.qty,
        price: d.price,
        color: d.color,
      ));
    }
    if (items.isEmpty) return;

    final method = payment.selected;
    final total = cart.total;

    final String? orderId;
    try {
      // The order is always created 'pending' first (even for gateways). A real
      // backend would flip it to 'paid' on the provider callback; here the
      // redirect sheet simulates that. Cash simply rests at 'pending'.
      orderId = await orders.placeOrder(
        items: items,
        total: total,
        address: loc.address ?? kDeliveryAddress,
        lat: loc.lat,
        lng: loc.lng,
        paymentMethod: method.label,
        paymentProvider: method.providerKey,
        customerName: auth.displayName,
        restaurantId: cart.restaurantId ?? '',
        restaurantName: catalog.restaurantById(cart.restaurantId ?? '')?.name ?? '',
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('${t.couldNotPlaceOrder}: $e')));
      return;
    }

    // Order creation failed (e.g. offline / no repo): nothing was written, so
    // keep the cart and tell the user instead of faking a success.
    if (orderId == null) {
      messenger.showSnackBar(SnackBar(content: Text(t.couldNotPlaceOrder)));
      return;
    }

    final gateway = method.isGateway ? gatewayForProvider(method.providerKey) : null;

    // Cash / card: the order stands, go straight to tracking and clear the cart.
    // A (mock) saved card is treated as charged immediately; cash rests at
    // 'pending' (paid on delivery).
    if (gateway == null) {
      if (method.providerKey == 'card') {
        await orders.updatePaymentStatus(orderId, kPaymentPaid);
      }
      cart.clear();
      nav.openTracking();
      return;
    }

    // Payme / Click: open the redirect sheet. The cart is kept until payment
    // actually succeeds, so a failed attempt can be retried with another method.
    if (!context.mounted) return;
    await _showGatewaySheet(context, gateway: gateway, orderId: orderId, amountUsd: total);
  }

  Future<void> _showGatewaySheet(
    BuildContext context, {
    required PaymentGateway gateway,
    required String orderId,
    required double amountUsd,
  }) async {
    final orders = context.read<OrdersProvider>();
    final nav = context.read<NavigationProvider>();
    final cart = context.read<CartProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final t = context.read<LocaleProvider>().t;

    // true = paid, false = failed, null = dismissed without deciding.
    final paid = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _PaymentGatewaySheet(
        gateway: gateway,
        orderId: orderId,
        amountUsd: amountUsd,
      ),
    );

    if (paid == true) {
      try {
        await orders.updatePaymentStatus(orderId, kPaymentPaid);
        cart.clear();
        nav.openTracking();
      } catch (_) {
        // The payment "succeeded" but recording it didn't — keep the cart and
        // let the user try again rather than losing the order silently.
        messenger.showSnackBar(SnackBar(content: Text(t.couldNotPlaceOrder)));
      }
    } else if (paid == false) {
      await orders.updatePaymentStatus(orderId, kPaymentFailed);
      messenger.showSnackBar(SnackBar(content: Text(t.tryAnotherMethod)));
      // Cart intentionally kept so the user can retry with another method.
    }
    // paid == null → leave the order pending and stay on checkout.
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final loc = context.watch<LocationProvider>();
    final payment = context.watch<PaymentProvider>();
    final nav = context.read<NavigationProvider>();
    final t = context.watch<LocaleProvider>().t;

    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.only(bottom: 112),
          children: [
            const SizedBox(height: 12),
            HeaderBar(title: t.checkout, onBack: () => nav.go(Screen.cart)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Column(
                children: [
                  _addressCard(context, loc),
                  const SizedBox(height: 16),
                  _deliveryTimeCard(cart, t),
                  const SizedBox(height: 16),
                  _paymentCard(context, payment, t),
                  const SizedBox(height: 16),
                  SoftCard(
                    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
                    child: _summary(
                      cart,
                      t,
                      // select (not read) so a late restaurants stream updates
                      // the line, but the 4.5s promo tick doesn't re-render.
                      context.select<CatalogProvider, String>(
                        (c) => c.restaurantById(cart.restaurantId ?? '')?.name ?? '',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [AppColors.screenBg, Color(0x00FFF6E9)],
                stops: [0.55, 1],
              ),
            ),
            child: _PlaceOrderButton(
              amountLabel: money(cart.total),
              onPlace: () => _placeOrder(context),
            ),
          ),
        ),
      ],
    );
  }

  Widget _label(String text) => Text(text,
      style: nunito(size: 11, weight: FontWeight.w800, color: AppColors.primary, letterSpacing: 0.9));

  Widget _addressCard(BuildContext context, LocationProvider loc) {
    final t = context.watch<LocaleProvider>().t;
    final hasAddress = loc.address != null;
    return GestureDetector(
      onTap: () => _pickAddress(context, loc),
      child: SoftCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _label(t.deliveryAddress.toUpperCase()),
            const SizedBox(height: 13),
            _miniMap(context, loc),
            const SizedBox(height: 13),
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(color: AppColors.peach, shape: BoxShape.circle),
                  alignment: Alignment.center,
                  child: const Text('📍', style: TextStyle(fontSize: 20)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    loc.loading ? t.detectingAddress : (loc.address ?? t.chooseAddress),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: baloo(
                      size: 15,
                      weight: FontWeight.w700,
                      color: hasAddress ? AppColors.textDark : AppColors.textMuted,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(color: AppColors.peach, borderRadius: BorderRadius.circular(999)),
                  child: Text(hasAddress ? t.change : t.select,
                      style: nunito(size: 13, weight: FontWeight.w800, color: AppColors.primary)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _miniMap(BuildContext context, LocationProvider loc) {
    if (!loc.hasLocation) {
      final t = context.watch<LocaleProvider>().t;
      return Container(
        height: 120,
        decoration: BoxDecoration(
          color: AppColors.screenBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.divider),
        ),
        alignment: Alignment.center,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.map_outlined, color: AppColors.textFaint, size: 26),
            const SizedBox(height: 6),
            Text(t.tapToPickOnMap,
                style: nunito(size: 12, weight: FontWeight.w700, color: AppColors.textMuted)),
          ],
        ),
      );
    }
    final point = LatLng(loc.lat!, loc.lng!);
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        height: 120,
        child: IgnorePointer(
          child: FlutterMap(
            options: MapOptions(
              initialCenter: point,
              initialZoom: 15.5,
              interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.asilbek.foodflow',
              ),
              MarkerLayer(markers: [
                Marker(
                  point: point,
                  width: 40,
                  height: 40,
                  alignment: Alignment.bottomCenter,
                  child: const Icon(Icons.location_on, color: AppColors.primary, size: 34),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _paymentCard(BuildContext context, PaymentProvider payment, AppText t) {
    final method = payment.selected;
    final name = method.isCash ? t.cashOnDelivery : method.label;
    return GestureDetector(
      onTap: () => _showPaymentSheet(context, payment, t),
      child: SoftCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _label(t.payment.toUpperCase()),
            const SizedBox(height: 13),
            Row(
              children: [
                if (method.isGateway)
                  PaymentBrandBadge(
                    method.providerKey,
                    fontSize: 15,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                  )
                else
                  Container(
                    width: 50,
                    height: 50,
                    decoration: const BoxDecoration(color: AppColors.peach, shape: BoxShape.circle),
                    alignment: Alignment.center,
                    child: Text(method.emoji, style: const TextStyle(fontSize: 22)),
                  ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(name, style: baloo(size: 16, weight: FontWeight.w700)),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(color: AppColors.peach, borderRadius: BorderRadius.circular(999)),
                  child: Text(t.change,
                      style: nunito(size: 13, weight: FontWeight.w800, color: AppColors.primary)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showPaymentSheet(BuildContext context, PaymentProvider payment, AppText t) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _PaymentSheet(
        title: t.selectPayment,
        addNewLabel: t.addNewCard,
        methods: payment.methods,
        selectedId: payment.selectedId,
        cashLabel: t.cashOnDelivery,
        onSelect: (id) {
          payment.select(id);
          Navigator.of(sheetContext).pop();
        },
        onAddCard: () {
          Navigator.of(sheetContext).pop();
          showAddCardSheet(context);
        },
      ),
    );
  }

  Widget _deliveryTimeCard(CartProvider cart, AppText t) {
    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(t.deliveryTime.toUpperCase()),
          const SizedBox(height: 13),
          Row(
            children: [
              Expanded(
                child: _timeOption(
                  selected: cart.deliveryOption == DeliveryOption.standard,
                  title: t.standard,
                  sub: '${t.min2030} · ${t.free}',
                  onTap: () => cart.setDeliveryOption(DeliveryOption.standard),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _timeOption(
                  selected: cart.deliveryOption == DeliveryOption.express,
                  title: t.express,
                  sub: '${t.min1015} · \$3.99',
                  onTap: () => cart.setDeliveryOption(DeliveryOption.express),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _timeOption({
    required bool selected,
    required String title,
    required String sub,
    required VoidCallback onTap,
  }) {
    return PressableScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: selected ? AppColors.green : const Color(0xFFFBF1E0),
          borderRadius: BorderRadius.circular(20),
          boxShadow: selected
              ? [BoxShadow(color: AppColors.green.withValues(alpha: 0.30), blurRadius: 16, offset: const Offset(0, 8))]
              : null,
        ),
        child: Column(
          children: [
            Text(title,
                style: baloo(size: 15, weight: FontWeight.w800, color: selected ? Colors.white : AppColors.textBody)),
            const SizedBox(height: 2),
            Text(sub,
                style: nunito(
                    size: 12,
                    weight: FontWeight.w700,
                    color: selected ? Colors.white.withValues(alpha: 0.92) : AppColors.textMuted)),
          ],
        ),
      ),
    );
  }

  Widget _summary(CartProvider cart, AppText t, String restaurantName) {
    Widget row(String label, String value, {Color? valueColor, bool bold = false}) => Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: nunito(size: 14, weight: FontWeight.w700, color: AppColors.textBody)),
            Text(value,
                style: nunito(
                    size: 14,
                    weight: bold ? FontWeight.w800 : FontWeight.w700,
                    color: valueColor ?? AppColors.textBody)),
          ],
        );

    return Column(
      children: [
        if (restaurantName.isNotEmpty) ...[
          Align(
            alignment: Alignment.centerLeft,
            child: Text('🏪 ${t.fromRestaurant} $restaurantName',
                style: nunito(size: 13, weight: FontWeight.w800, color: AppColors.textSoft)),
          ),
          const SizedBox(height: 13),
        ],
        row('${cart.cartCount} ${t.items}', money(cart.subtotal)),
        const SizedBox(height: 11),
        row('🛵 ${t.delivery}', cart.delivery == 0 ? t.free : money(cart.delivery),
            valueColor: AppColors.green, bold: true),
        const SizedBox(height: 11),
        row(t.serviceFee, money(cart.service)),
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
}

/// The bottom "Place order" CTA. Stateful so it can guard against double-taps:
/// creating a Firestore order (and opening a gateway sheet) is async, and a
/// rapid second tap would otherwise place a duplicate order from the same cart.
class _PlaceOrderButton extends StatefulWidget {
  final String amountLabel;
  final Future<void> Function() onPlace;
  const _PlaceOrderButton({required this.amountLabel, required this.onPlace});

  @override
  State<_PlaceOrderButton> createState() => _PlaceOrderButtonState();
}

class _PlaceOrderButtonState extends State<_PlaceOrderButton> {
  bool _busy = false;

  Future<void> _handle() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.onPlace();
    } finally {
      // The tracking navigation unmounts this button on success, hence the guard.
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<LocaleProvider>().t;
    return PressableScale(
      onTap: _busy ? null : _handle,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 18),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(999),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.42),
              blurRadius: 32,
              offset: const Offset(0, 18),
            ),
          ],
        ),
        child: _busy
            ? const SizedBox(
                height: 24,
                child: Center(
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2.6, color: Colors.white),
                  ),
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${t.placeOrder} 🎉',
                      style: baloo(size: 18, weight: FontWeight.w800, color: Colors.white)),
                  Text(widget.amountLabel,
                      style: baloo(size: 19, weight: FontWeight.w800, color: Colors.white)),
                ],
              ),
      ),
    );
  }
}

class _PaymentSheet extends StatelessWidget {
  final String title;
  final String addNewLabel;
  final String cashLabel;
  final List<PaymentMethod> methods;
  final String selectedId;
  final ValueChanged<String> onSelect;
  final VoidCallback onAddCard;
  const _PaymentSheet({
    required this.title,
    required this.addNewLabel,
    required this.cashLabel,
    required this.methods,
    required this.selectedId,
    required this.onSelect,
    required this.onAddCard,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.divider,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(title, style: baloo(size: 20, weight: FontWeight.w800)),
              const SizedBox(height: 14),
              for (int i = 0; i < methods.length; i++) ...[
                if (i > 0) const SizedBox(height: 10),
                _option(methods[i]),
              ],
              const SizedBox(height: 10),
              _addNewRow(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _option(PaymentMethod m) {
    final selected = m.id == selectedId;
    final name = m.isCash ? cashLabel : m.label;
    return PressableScale(
      onTap: () => onSelect(m.id),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        decoration: BoxDecoration(
          color: selected ? AppColors.peach : AppColors.screenBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.divider,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            if (m.isGateway)
              PaymentBrandBadge(m.providerKey)
            else
              Text(m.emoji, style: const TextStyle(fontSize: 22)),
            const SizedBox(width: 14),
            Expanded(
              child: Text(name,
                  style: nunito(
                      size: 15,
                      weight: FontWeight.w800,
                      color: selected ? AppColors.primary : AppColors.textDark)),
            ),
            if (selected) const Icon(Icons.check_circle, color: AppColors.primary, size: 22),
          ],
        ),
      ),
    );
  }

  Widget _addNewRow() {
    return PressableScale(
      onTap: onAddCard,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        decoration: BoxDecoration(
          color: AppColors.screenBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.divider, width: 1.5),
        ),
        child: Text(addNewLabel,
            style: nunito(size: 15, weight: FontWeight.w800, color: AppColors.primary)),
      ),
    );
  }
}

/// The Payme/Click redirect sheet. Shows a "Redirecting to …" spinner with the
/// UZS amount, then (in demo mode, after ~2s) reveals Simulate success / failure
/// and a small "Open real payment page" link. Pops with `true` (paid), `false`
/// (failed) or `null` (dismissed).
class _PaymentGatewaySheet extends StatefulWidget {
  final PaymentGateway gateway;
  final String orderId;
  final double amountUsd;
  const _PaymentGatewaySheet({
    required this.gateway,
    required this.orderId,
    required this.amountUsd,
  });

  @override
  State<_PaymentGatewaySheet> createState() => _PaymentGatewaySheetState();
}

class _PaymentGatewaySheetState extends State<_PaymentGatewaySheet> {
  Timer? _timer;

  /// Once the (simulated) redirect settles, the demo controls appear.
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    // Mimic the round-trip to the provider's page before showing the outcome.
    _timer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _ready = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _openRealPage() async {
    final t = context.read<LocaleProvider>().t;
    final messenger = ScaffoldMessenger.of(context);
    final url = widget.gateway.buildPaymentUrl(
      orderId: widget.orderId,
      amountUzs: usdToUzs(widget.amountUsd),
    );
    try {
      final ok = await launchUrl(url, mode: LaunchMode.externalApplication);
      if (!ok && mounted) {
        messenger.showSnackBar(SnackBar(content: Text(t.couldNotOpenPayment)));
      }
    } catch (_) {
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text(t.couldNotOpenPayment)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<LocaleProvider>().t;
    final amountUzs = usdToUzs(widget.amountUsd);
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.divider,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  PaymentBrandBadge(widget.gateway.id, fontSize: 15),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(t.redirectingTo(widget.gateway.title),
                        style: baloo(size: 18, weight: FontWeight.w800)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Center(
                child: Text('≈ ${moneyUzs(amountUzs)}',
                    style: baloo(size: 24, weight: FontWeight.w800, color: AppColors.primary)),
              ),
              const SizedBox(height: 2),
              Center(
                child: Text(money(widget.amountUsd),
                    style: nunito(size: 13, weight: FontWeight.w700, color: AppColors.textMuted)),
              ),
              const SizedBox(height: 24),
              if (!_ready) ...[
                const Center(child: CircularProgressIndicator(color: AppColors.primary)),
                const SizedBox(height: 16),
                Center(
                  child: Text(t.demoPaymentNote,
                      textAlign: TextAlign.center,
                      style: nunito(size: 12, weight: FontWeight.w700, color: AppColors.textMuted)),
                ),
              ] else ...[
                if (kPaymentDemoMode) ...[
                  _sheetButton(
                    label: t.simulatePaymentSuccess,
                    background: AppColors.green,
                    onTap: () => Navigator.of(context).pop(true),
                  ),
                  const SizedBox(height: 10),
                  _sheetButton(
                    label: t.simulatePaymentFailure,
                    background: Colors.white,
                    foreground: AppColors.primary,
                    border: AppColors.primary,
                    onTap: () => Navigator.of(context).pop(false),
                  ),
                  const SizedBox(height: 16),
                ],
                Center(
                  child: GestureDetector(
                    onTap: _openRealPage,
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(t.openRealPaymentPage,
                          style: nunito(size: 13, weight: FontWeight.w800, color: AppColors.textMuted)),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 4),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sheetButton({
    required String label,
    required Color background,
    required VoidCallback onTap,
    Color foreground = Colors.white,
    Color? border,
  }) {
    return PressableScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(999),
          border: border != null ? Border.all(color: border, width: 1.5) : null,
        ),
        child: Text(label, style: baloo(size: 16, weight: FontWeight.w800, color: foreground)),
      ),
    );
  }
}
