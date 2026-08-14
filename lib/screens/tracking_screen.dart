import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../l10n/app_text.dart';
import '../models.dart';
import '../providers/locale_provider.dart';
import '../providers/navigation_provider.dart';
import '../providers/orders_provider.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/pressable.dart';

// Mock courier identity (no real driver assignment in this build).
const String _courierName = 'Marco D.';
const String _courierRating = '4.9';
const String _courierPhoneDial = '+998901234567';

class TrackingScreen extends StatelessWidget {
  const TrackingScreen({super.key});

  static const _stepEmojis = ['📝', '🍳', '🛵', '🎉'];

  String _stepLabel(AppText t, int i) => switch (i) {
    0 => t.statusPending,
    1 => t.statusCooking,
    2 => t.statusOnWay,
    _ => t.statusDelivered,
  };

  String _eta(int step, AppText t) {
    if (step >= 3) return t.etaArrived;
    if (step == 2) return t.etaArriving;
    if (step == 1) return t.etaCooking;
    return t.etaConfirming;
  }

  @override
  Widget build(BuildContext context) {
    final orders = context.watch<OrdersProvider>();
    final nav = context.read<NavigationProvider>();
    final t = context.watch<LocaleProvider>().t;
    final order = orders.activeOrder;

    if (!orders.hasActiveOrder) return _noOrder(nav, t);
    if (order == null) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }
    if (order.status == kOrderCancelled) return _cancelled(nav, t);

    final step = order.step;

    return ListView(
      padding: const EdgeInsets.only(bottom: 104),
      children: [
        const SizedBox(height: 12),
        HeaderBar(title: t.trackOrder, onBack: () => nav.go(Screen.home)),
        _map(order),
        if (order.restaurantName.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
            child: Text('🏪 ${order.restaurantName}',
                style: baloo(size: 16, weight: FontWeight.w800)),
          ),
        if (order.address.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
            child: Row(
              children: [
                const Icon(
                  Icons.location_on,
                  color: AppColors.primary,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    order.address,
                    style: nunito(
                      size: 13,
                      weight: FontWeight.w700,
                      color: AppColors.textSoft,
                    ),
                  ),
                ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
          child: Align(
            alignment: Alignment.centerLeft,
            child: PaymentStatusBadge(order: order, t: t),
          ),
        ),
        const SizedBox(height: 16),
        Column(
          children: [
            Text(
              _stepLabel(t, step.clamp(0, 3)),
              style: baloo(size: 23, weight: FontWeight.w800),
            ),
            const SizedBox(height: 2),
            Text(
              _eta(step, t),
              style: nunito(
                size: 14,
                weight: FontWeight.w700,
                color: AppColors.green,
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 0),
          child: _timeline(step, t),
        ),
        // Cancellation is only allowed while the order hasn't started cooking.
        if (order.status == 'placed')
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 14, 22, 0),
            child: _cancelButton(context, orders, order, t),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 0),
          child: _courier(context, order, t),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 0),
          child: _orderList(order, t),
        ),
      ],
    );
  }

  Widget _map(OrderModel order) {
    final lat = order.lat;
    final lng = order.lng;
    final hasLocation = lat != null && lng != null;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 22),
      height: 172,
      decoration: BoxDecoration(
        gradient: hasLocation
            ? null
            : const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFE6F2D6), Color(0xFFD9EEE2)],
              ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: softShadow(blur: 30, y: 14, opacity: 0.10),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (hasLocation)
            IgnorePointer(
              child: FlutterMap(
                options: MapOptions(
                  initialCenter: LatLng(lat, lng),
                  initialZoom: 15.5,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.none,
                  ),
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.asilbek.foodflow',
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: LatLng(lat, lng),
                        width: 44,
                        height: 44,
                        alignment: Alignment.bottomCenter,
                        child: const Icon(
                          Icons.location_on,
                          color: AppColors.primary,
                          size: 40,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            )
          else ...[
            CustomPaint(size: Size.infinite, painter: _DotGridPainter()),
            const FloatingEmoji(
              '🛵',
              size: 70,
              duration: Duration(milliseconds: 2600),
            ),
          ],
          Positioned(
            top: 14,
            left: 14,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const _PulseDot(),
                  const SizedBox(width: 6),
                  Text(
                    'LIVE',
                    style: nunito(
                      size: 11,
                      weight: FontWeight.w800,
                      color: AppColors.green,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _timeline(int step, AppText t) {
    return SoftCard(
      radius: 30,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 26),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          // Track spans from center of first node to center of last (insets ~36).
          const inset = 36.0;
          final trackWidth = width - inset * 2;
          final progress = (step / 3).clamp(0.0, 1.0);
          return Stack(
            children: [
              Positioned(
                left: inset,
                right: inset,
                top: 28,
                child: Container(
                  height: 5,
                  decoration: BoxDecoration(
                    color: AppColors.divider,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Positioned(
                left: inset,
                top: 28,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 700),
                  curve: Curves.easeOutCubic,
                  width: trackWidth * progress,
                  height: 5,
                  decoration: BoxDecoration(
                    color: AppColors.green,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (int i = 0; i < _stepEmojis.length; i++)
                    _node(i, step, t),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _node(int i, int step, AppText t) {
    final isDone = i < step;
    final isActive = i == step;
    final Color bg = isDone
        ? AppColors.green
        : isActive
        ? AppColors.primary
        : AppColors.divider;
    final Color fg = (!isDone && !isActive)
        ? AppColors.textFaint
        : Colors.white;
    final ringColor = isActive
        ? AppColors.primary.withValues(alpha: 0.18)
        : isDone
        ? AppColors.green.withValues(alpha: 0.15)
        : Colors.transparent;

    Widget circle = Container(
      width: 60,
      height: 60,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: ringColor, spreadRadius: 6, blurRadius: 0),
        ],
      ),
      alignment: Alignment.center,
      child: Text(_stepEmojis[i], style: TextStyle(fontSize: 26, color: fg)),
    );

    if (isActive) circle = _Bounce(child: circle);

    return SizedBox(
      width: 64,
      child: Column(
        children: [
          circle,
          const SizedBox(height: 9),
          Text(
            _stepLabel(t, i),
            textAlign: TextAlign.center,
            style: nunito(
              size: 11,
              weight: FontWeight.w800,
              height: 1.1,
              color: (!isDone && !isActive)
                  ? AppColors.textFaint
                  : AppColors.textDark,
            ),
          ),
        ],
      ),
    );
  }

  Widget _courier(BuildContext context, OrderModel order, AppText t) {
    // A courier is only "assigned" once the order is out for delivery.
    final assigned =
        order.status == 'delivering' || order.status == 'delivered';
    if (!assigned) {
      return SoftCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          children: [
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                t.lookingForCourier,
                style: nunito(
                  size: 13,
                  weight: FontWeight.w800,
                  color: AppColors.textSoft,
                ),
              ),
            ),
            const Text('🔍', style: TextStyle(fontSize: 20)),
          ],
        ),
      );
    }

    return SoftCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: const BoxDecoration(
              color: AppColors.peach,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const Text('🧑‍🍳', style: TextStyle(fontSize: 26)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _courierName,
                  style: baloo(size: 16, weight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  '⭐ $_courierRating · ${t.yourDeliveryRider}',
                  style: nunito(
                    size: 12,
                    weight: FontWeight.w700,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          CircleIconButton(
            glyph: '📞',
            size: 44,
            fontSize: 19,
            background: AppColors.green,
            onTap: () => _callCourier(context, t),
            shadow: [
              BoxShadow(
                color: AppColors.green.withValues(alpha: 0.30),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          const SizedBox(width: 10),
          CircleIconButton(
            glyph: '💬',
            size: 44,
            fontSize: 19,
            background: AppColors.peach,
            shadow: const [],
            onTap: () => _openChat(context),
          ),
        ],
      ),
    );
  }

  Future<void> _callCourier(BuildContext context, AppText t) async {
    final messenger = ScaffoldMessenger.of(context);
    final uri = Uri(scheme: 'tel', path: _courierPhoneDial);
    try {
      final ok = await launchUrl(uri);
      if (!ok) messenger.showSnackBar(SnackBar(content: Text(t.couldNotCall)));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(t.couldNotCall)));
    }
  }

  void _openChat(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _CourierChatSheet(),
    );
  }

  Widget _orderList(OrderModel order, AppText t) {
    return SoftCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${t.yourOrder.toUpperCase()} · ${order.itemCount} ${t.items.toUpperCase()}',
            style: nunito(
              size: 11,
              weight: FontWeight.w800,
              color: AppColors.primary,
              letterSpacing: 0.9,
            ),
          ),
          const SizedBox(height: 12),
          for (final item in order.items) _orderRow(item),
        ],
      ),
    );
  }

  Widget _orderRow(OrderItem item) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: item.color,
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: Text(item.emoji, style: const TextStyle(fontSize: 22)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              '${item.qty}× ${item.name}',
              style: nunito(
                size: 14,
                weight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
          ),
          Text(
            money(item.lineTotal),
            style: baloo(
              size: 14,
              weight: FontWeight.w800,
              color: AppColors.textBody,
            ),
          ),
        ],
      ),
    );
  }

  // Outline-style button so it doesn't compete with the primary CTAs.
  Widget _cancelButton(
    BuildContext context,
    OrdersProvider orders,
    OrderModel order,
    AppText t,
  ) {
    return GestureDetector(
      onTap: () => _confirmCancel(context, orders, order, t),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppColors.primary, width: 1.5),
        ),
        alignment: Alignment.center,
        child: Text(
          t.cancelOrder,
          style: baloo(
            size: 15,
            weight: FontWeight.w800,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }

  Future<void> _confirmCancel(
    BuildContext context,
    OrdersProvider orders,
    OrderModel order,
    AppText t,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          t.cancelConfirm,
          style: baloo(size: 18, weight: FontWeight.w800),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              t.keepOrder,
              style: nunito(
                size: 14,
                weight: FontWeight.w800,
                color: AppColors.textMuted,
              ),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(t.cancelOrder),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await orders.cancelOrder(order.id);
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(t.couldNotCancelOrder)));
    }
  }

  // Terminal state shown once an order has been cancelled.
  Widget _cancelled(NavigationProvider nav, AppText t) {
    return ListView(
      padding: const EdgeInsets.only(bottom: 104),
      children: [
        const SizedBox(height: 12),
        HeaderBar(title: t.trackOrder, onBack: () => nav.go(Screen.home)),
        Padding(
          padding: const EdgeInsets.fromLTRB(30, 60, 30, 0),
          child: Column(
            children: [
              const Text('🙅', style: TextStyle(fontSize: 72)),
              const SizedBox(height: 12),
              Text(
                t.orderCancelled,
                style: baloo(size: 20, weight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                t.orderCancelledHint,
                textAlign: TextAlign.center,
                style: nunito(
                  size: 14,
                  weight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 20),
              GestureDetector(
                onTap: () => nav.go(Screen.home),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 13,
                  ),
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
                  child: Text(
                    t.browseMenu,
                    style: baloo(
                      size: 15,
                      weight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _noOrder(NavigationProvider nav, AppText t) {
    return ListView(
      padding: const EdgeInsets.only(bottom: 104),
      children: [
        const SizedBox(height: 12),
        HeaderBar(title: t.trackOrder, onBack: () => nav.go(Screen.home)),
        Padding(
          padding: const EdgeInsets.fromLTRB(30, 60, 30, 0),
          child: Column(
            children: [
              const FloatingEmoji('🧾', size: 72),
              const SizedBox(height: 12),
              Text(
                t.noActiveOrder,
                style: baloo(size: 20, weight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                t.noActiveOrderHint,
                textAlign: TextAlign.center,
                style: nunito(
                  size: 14,
                  weight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 20),
              GestureDetector(
                onTap: () => nav.go(Screen.home),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 13,
                  ),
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
                  child: Text(
                    t.browseMenu,
                    style: baloo(
                      size: 15,
                      weight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A single chat line: from the courier (left) or the customer (right).
class _ChatMsg {
  final String text;
  final bool fromCourier;
  const _ChatMsg(this.text, {required this.fromCourier});
}

/// Mock courier chat. Messages live only in local state (no Firestore).
class _CourierChatSheet extends StatefulWidget {
  const _CourierChatSheet();

  @override
  State<_CourierChatSheet> createState() => _CourierChatSheetState();
}

class _CourierChatSheetState extends State<_CourierChatSheet> {
  final List<_ChatMsg> _messages = [];

  @override
  void initState() {
    super.initState();
    final t = context.read<LocaleProvider>().t;
    _messages
      ..add(_ChatMsg(t.chatCourierHi, fromCourier: true))
      ..add(_ChatMsg(t.chatCourierEta, fromCourier: true));
  }

  void _send(String text) {
    setState(() => _messages.add(_ChatMsg(text, fromCourier: false)));
    // A little canned acknowledgement so the chat feels alive.
    final t = context.read<LocaleProvider>().t;
    Future.delayed(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      setState(
        () => _messages.add(_ChatMsg(t.chatCourierAck, fromCourier: true)),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<LocaleProvider>().t;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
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
                const SizedBox(height: 14),
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: const BoxDecoration(
                        color: AppColors.peach,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: const Text(
                        '🧑‍🍳',
                        style: TextStyle(fontSize: 20),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _courierName,
                          style: baloo(size: 16, weight: FontWeight.w800),
                        ),
                        Text(
                          t.yourDeliveryRider,
                          style: nunito(
                            size: 12,
                            weight: FontWeight.w700,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 260),
                  child: ListView(
                    shrinkWrap: true,
                    reverse: true,
                    children: [for (final m in _messages.reversed) _bubble(m)],
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _quickReply(t.chatReplyWaiting),
                    _quickReply(t.chatReplyCallMe),
                    _quickReply(t.chatReplyThanks),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _bubble(_ChatMsg m) {
    final courier = m.fromCourier;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Align(
        alignment: courier ? Alignment.centerLeft : Alignment.centerRight,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 260),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: courier ? AppColors.screenBg : AppColors.primary,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: Radius.circular(courier ? 4 : 18),
              bottomRight: Radius.circular(courier ? 18 : 4),
            ),
          ),
          child: Text(
            m.text,
            style: nunito(
              size: 14,
              weight: FontWeight.w700,
              color: courier ? AppColors.textDark : Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  Widget _quickReply(String text) {
    return PressableScale(
      onTap: () => _send(text),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppColors.primary, width: 1.5),
        ),
        child: Text(
          text,
          style: nunito(
            size: 13,
            weight: FontWeight.w800,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }
}

class _DotGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = AppColors.green.withValues(alpha: 0.12);
    const gap = 26.0;
    for (double y = 0; y < size.height; y += gap) {
      for (double x = 0; x < size.width; x += gap) {
        canvas.drawCircle(Offset(x, y), 2, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PulseDot extends StatefulWidget {
  const _PulseDot();
  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween(begin: 0.4, end: 1.0).animate(_c),
      child: Container(
        width: 8,
        height: 8,
        decoration: const BoxDecoration(
          color: AppColors.green,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

/// Small vertical bounce for the active timeline node (CSS `bnc`).
class _Bounce extends StatefulWidget {
  final Widget child;
  const _Bounce({required this.child});
  @override
  State<_Bounce> createState() => _BounceState();
}

class _BounceState extends State<_Bounce> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, child) {
        final t = Curves.easeInOut.transform(_c.value);
        return Transform.translate(offset: Offset(0, -6 * t), child: child);
      },
      child: widget.child,
    );
  }
}
