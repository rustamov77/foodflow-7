import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../providers/locale_provider.dart';
import '../services/order_repository.dart';
import '../theme.dart';
import '../widgets/common.dart';

class AdminOrdersPage extends StatefulWidget {
  /// When set (restaurant-admin), only this restaurant's orders are shown.
  final String? restaurantId;
  const AdminOrdersPage({super.key, this.restaurantId});

  @override
  State<AdminOrdersPage> createState() => _AdminOrdersPageState();
}

class _AdminOrdersPageState extends State<AdminOrdersPage> {
  late final Stream<List<OrderModel>> _stream;

  @override
  void initState() {
    super.initState();
    final repo = context.read<OrderRepository>();
    _stream = widget.restaurantId == null
        ? repo.watchAllOrders()
        : repo.watchOrdersByRestaurant(widget.restaurantId!);
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.read<OrderRepository>();
    final t = context.watch<LocaleProvider>().t;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
              child: Text(t.adminOrders, style: baloo(size: 26, weight: FontWeight.w800)),
            ),
            Expanded(
              child: StreamBuilder<List<OrderModel>>(
                stream: _stream,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return _center(t.adminCouldntLoadOrders);
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator(color: AppColors.primary));
                  }
                  final orders = snapshot.data!;
                  if (orders.isEmpty) return _center(t.adminNoOrders);
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                    itemCount: orders.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) => _OrderRow(order: orders[i], repo: repo),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _center(String text) => Center(
        child: Text(text, style: nunito(size: 14, weight: FontWeight.w600, color: AppColors.textMuted)),
      );
}

class _OrderRow extends StatelessWidget {
  final OrderModel order;
  final OrderRepository repo;
  const _OrderRow({required this.order, required this.repo});

  @override
  Widget build(BuildContext context) {
    final t = context.watch<LocaleProvider>().t;
    final names = order.items.map((i) => '${i.qty}× ${i.name}').join(', ');
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: softShadow(blur: 18, y: 8, opacity: 0.07),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StatusBadge(order.status, label: t.orderStatusText(order.status)),
              const SizedBox(width: 12),
              Text('#${order.id.length >= 6 ? order.id.substring(0, 6) : order.id}',
                  style: nunito(size: 12, weight: FontWeight.w800, color: AppColors.textMuted)),
              if (order.customerName.isNotEmpty) ...[
                const SizedBox(width: 8),
                Flexible(
                  child: Text('👤 ${order.customerName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: nunito(size: 12, weight: FontWeight.w700, color: AppColors.textSoft)),
                ),
              ],
              const Spacer(),
              Text(orderTimeLabel(order.createdAt),
                  style: nunito(size: 12, weight: FontWeight.w700, color: AppColors.textMuted)),
            ],
          ),
          const SizedBox(height: 10),
          if (order.restaurantName.isNotEmpty) ...[
            Text('🏪 ${order.restaurantName}',
                style: nunito(size: 13, weight: FontWeight.w800, color: AppColors.textSoft)),
            const SizedBox(height: 4),
          ],
          Text(names, style: nunito(size: 13, weight: FontWeight.w700, color: AppColors.textSoft)),
          const SizedBox(height: 4),
          Text('📍 ${order.address}',
              style: nunito(size: 12, weight: FontWeight.w600, color: AppColors.textMuted)),
          if (order.paymentMethod.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text('💳 ${order.paymentMethod}',
                style: nunito(size: 12, weight: FontWeight.w600, color: AppColors.textMuted)),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              PaymentStatusBadge(order: order, t: t),
              const SizedBox(width: 8),
              Text('${order.paymentProvider} · ${order.paymentStatus}',
                  style: nunito(size: 11, weight: FontWeight.w700, color: AppColors.textMuted)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text('${order.itemCount} ${t.adminItems}',
                  style: nunito(size: 13, weight: FontWeight.w700, color: AppColors.textMuted)),
              const Spacer(),
              Text(money(order.total), style: baloo(size: 18, weight: FontWeight.w800, color: AppColors.primary)),
            ],
          ),
          const Divider(height: 24, color: AppColors.divider),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              // A cancelled order is terminal — status changes are disabled so
              // it can't be revived.
              for (final status in kOrderStatuses)
                _StatusButton(
                  status: status,
                  label: t.orderStatusText(status),
                  selected: order.status == status,
                  enabled: order.status != kOrderCancelled,
                  onTap: () => repo.updateStatus(order.id, status),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusButton extends StatelessWidget {
  final String status;
  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;
  const _StatusButton(
      {required this.status,
      required this.label,
      required this.selected,
      required this.onTap,
      this.enabled = true});

  @override
  Widget build(BuildContext context) {
    final color = orderStatusColor(status);
    return Opacity(
      opacity: enabled ? 1 : 0.4,
      child: GestureDetector(
        onTap: (selected || !enabled) ? null : onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: selected ? color : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: selected ? color : AppColors.divider, width: 1.5),
          ),
          child: Text(label,
              style: nunito(
                  size: 12,
                  weight: FontWeight.w800,
                  color: selected ? Colors.white : AppColors.textSoft)),
        ),
      ),
    );
  }
}
