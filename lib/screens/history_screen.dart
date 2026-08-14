import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models.dart';
import '../providers/auth_provider.dart';
import '../providers/locale_provider.dart';
import '../providers/navigation_provider.dart';
import '../providers/orders_provider.dart';
import '../theme.dart';
import '../widgets/common.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  Stream<List<OrderModel>>? _stream;
  String? _uid;

  @override
  Widget build(BuildContext context) {
    // (Re)build the stream on first build and whenever the uid changes
    // (e.g. once the anonymous sign-in completes).
    final uid = context.watch<AuthProvider>().uid;
    final t = context.watch<LocaleProvider>().t;
    if (_stream == null || uid != _uid) {
      _uid = uid;
      _stream = context.read<OrdersProvider>().watchUserOrders(uid);
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: 104),
      children: [
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 16),
          child: Text('${t.myOrders} 🧾', style: baloo(size: 24, weight: FontWeight.w800)),
        ),
        StreamBuilder<List<OrderModel>>(
          stream: _stream,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _message(t.couldntLoadOrders);
            }
            if (!snapshot.hasData) {
              return const Padding(
                padding: EdgeInsets.only(top: 40),
                child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
              );
            }
            final orders = snapshot.data!;
            if (orders.isEmpty) {
              return _message(t.noOrdersYet);
            }
            return Column(
              children: [
                for (final order in orders)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 0, 22, 12),
                    child: _OrderCard(order: order),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _message(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(30, 40, 30, 0),
      child: Column(
        children: [
          const Text('📭', style: TextStyle(fontSize: 56)),
          const SizedBox(height: 12),
          Text(text,
              textAlign: TextAlign.center,
              style: nunito(size: 14, weight: FontWeight.w600, color: AppColors.textMuted)),
        ],
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final OrderModel order;
  const _OrderCard({required this.order});

  @override
  Widget build(BuildContext context) {
    final t = context.watch<LocaleProvider>().t;
    final names = order.items.map((i) => '${i.qty}× ${i.name}').join(', ');
    return GestureDetector(
      onTap: () {
        context.read<OrdersProvider>().openOrder(order.id);
        context.read<NavigationProvider>().openTracking();
      },
      child: SoftCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                StatusBadge(order.status, label: t.orderStatusText(order.status)),
                Text(orderTimeLabel(order.createdAt),
                    style: nunito(size: 12, weight: FontWeight.w700, color: AppColors.textMuted)),
              ],
            ),
            const SizedBox(height: 10),
            if (order.restaurantName.isNotEmpty) ...[
              Text('🏪 ${order.restaurantName}',
                  style: baloo(size: 15, weight: FontWeight.w800)),
              const SizedBox(height: 6),
            ],
            Text(order.items.map((i) => i.emoji).join(' '), style: const TextStyle(fontSize: 20)),
            const SizedBox(height: 6),
            Text(names,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: nunito(size: 13, weight: FontWeight.w700, color: AppColors.textSoft)),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: PaymentStatusBadge(order: order, t: t),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('${order.itemCount} ${t.items}',
                    style: nunito(size: 13, weight: FontWeight.w700, color: AppColors.textMuted)),
                Text(money(order.total),
                    style: baloo(size: 18, weight: FontWeight.w800, color: AppColors.primary)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
