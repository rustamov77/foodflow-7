import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../providers/auth_provider.dart';
import '../services/admin_repository.dart';
import '../services/dish_repository.dart';
import '../theme.dart';
import 'admin_app.dart';

// Admin-panel strings (the admin UI is English-only).
const _kTitle = 'Admins';
const _kAddAdmin = 'Add admin';
const _kNoAdmins = 'No admins yet.';
const _kCouldntLoad = "Couldn't load admins.";
const _kSuper = 'Super';
const _kRestaurantRole = 'Restaurant';
const _kEmailHint = 'Email (lowercase)';
const _kRole = 'Role';
const _kSelectRestaurant = 'Select a restaurant';
const _kCancel = 'Cancel';
const _kSave = 'Save';
const _kDelete = 'Delete';
const _kRemoveAdmin = 'Remove admin access';
const _kEmailRequired = 'Enter a valid email';
const _kRestaurantRequired = 'Choose a restaurant for a restaurant admin';
const _kHint =
    'The owner must sign up in the app with this exact email and verify it. '
    'You only grant the role here — they create the account themselves.';

class AdminsPage extends StatefulWidget {
  const AdminsPage({super.key});

  @override
  State<AdminsPage> createState() => _AdminsPageState();
}

class _AdminsPageState extends State<AdminsPage> {
  late final Stream<List<AdminRole>> _adminsStream;
  late final Stream<List<Restaurant>> _restaurantsStream;

  @override
  void initState() {
    super.initState();
    _adminsStream = context.read<AdminRepository>().watchAllAdmins();
    _restaurantsStream = context.read<DishRepository>().watchRestaurants();
  }

  @override
  Widget build(BuildContext context) {
    final myEmail = (context.watch<AuthProvider>().user?.email ?? '').toLowerCase();
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: StreamBuilder<List<Restaurant>>(
          stream: _restaurantsStream,
          builder: (context, restSnap) {
            final restaurants = restSnap.data ?? const <Restaurant>[];
            final names = {for (final r in restaurants) r.id: r.name};
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
                  child: Row(
                    children: [
                      Text(_kTitle, style: baloo(size: 26, weight: FontWeight.w800)),
                      const Spacer(),
                      FilledButton.icon(
                        onPressed: () => _showAddDialog(context, restaurants),
                        style: FilledButton.styleFrom(backgroundColor: AppColors.green),
                        icon: const Icon(Icons.add),
                        label: const Text(_kAddAdmin),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: StreamBuilder<List<AdminRole>>(
                    stream: _adminsStream,
                    builder: (context, snap) {
                      if (snap.hasError) return _center(_kCouldntLoad);
                      if (!snap.hasData) {
                        return const Center(child: CircularProgressIndicator(color: AppColors.primary));
                      }
                      final admins = snap.data!;
                      if (admins.isEmpty) return _center(_kNoAdmins);
                      return ListView.separated(
                        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                        itemCount: admins.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (_, i) => _AdminRow(
                          admin: admins[i],
                          restaurantName: names[admins[i].restaurantId] ?? admins[i].restaurantId,
                          isSelf: admins[i].email.toLowerCase() == myEmail,
                          onDelete: () => _confirmDelete(context, admins[i]),
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, AdminRole admin) async {
    final repo = context.read<AdminRepository>();
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(_kRemoveAdmin),
        content: Text('Remove admin access for ${admin.email}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text(_kCancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(_kDelete),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await repo.deleteAdmin(admin.email);
    } catch (e) {
      final msg = '$e'.contains('permission-denied') ? 'Permission denied — super admin only.' : '$e';
      messenger.showSnackBar(SnackBar(content: Text('Could not remove admin: $msg')));
    }
  }

  void _showAddDialog(BuildContext context, List<Restaurant> restaurants) {
    showDialog<void>(
      context: context,
      builder: (_) => _AdminDialog(restaurants: restaurants),
    );
  }

  Widget _center(String text) => Center(
        child: Text(text, style: nunito(size: 14, weight: FontWeight.w600, color: AppColors.textMuted)),
      );
}

class _AdminRow extends StatelessWidget {
  final AdminRole admin;
  final String restaurantName;
  final bool isSelf;
  final VoidCallback onDelete;
  const _AdminRow({
    required this.admin,
    required this.restaurantName,
    required this.isSelf,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: softShadow(blur: 18, y: 8, opacity: 0.07),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(admin.email,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: baloo(size: 15, weight: FontWeight.w700)),
          ),
          const SizedBox(width: 12),
          _roleChip(),
          IconButton(
            onPressed: isSelf ? null : onDelete,
            icon: const Icon(Icons.delete_outline),
            color: AppColors.primary,
            tooltip: isSelf ? "You can't remove yourself" : _kDelete,
          ),
        ],
      ),
    );
  }

  Widget _roleChip() {
    final isSuper = admin.isSuper;
    final label = isSuper ? _kSuper : (restaurantName.isEmpty ? _kRestaurantRole : restaurantName);
    final color = isSuper ? AppColors.primary : AppColors.green;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: nunito(size: 12, weight: FontWeight.w800, color: color)),
    );
  }
}

class _AdminDialog extends StatefulWidget {
  final List<Restaurant> restaurants;
  const _AdminDialog({required this.restaurants});

  @override
  State<_AdminDialog> createState() => _AdminDialogState();
}

class _AdminDialogState extends State<_AdminDialog> {
  final _email = TextEditingController();
  AdminRoleType _role = AdminRoleType.restaurant;
  String? _restaurantId;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final repo = context.read<AdminRepository>();
    final email = _email.text.trim().toLowerCase();
    if (email.isEmpty || !email.contains('@')) {
      setState(() => _error = _kEmailRequired);
      return;
    }
    if (_role == AdminRoleType.restaurant && (_restaurantId == null || _restaurantId!.isEmpty)) {
      setState(() => _error = _kRestaurantRequired);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await repo.upsertAdmin(AdminRole(
        email: email,
        role: _role,
        restaurantId: _role == AdminRoleType.restaurant ? _restaurantId! : '',
      ));
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = '$e'.contains('permission-denied') ? 'Permission denied — super admin only.' : '$e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_kAddAdmin, style: baloo(size: 20, weight: FontWeight.w800)),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AdminField(controller: _email, hint: _kEmailHint, keyboardType: TextInputType.emailAddress),
                const SizedBox(height: 12),
                Text(_kRole, style: nunito(size: 12, weight: FontWeight.w800, color: AppColors.textMuted)),
                const SizedBox(height: 6),
                SegmentedButton<AdminRoleType>(
                  segments: const [
                    ButtonSegment(value: AdminRoleType.super_, label: Text(_kSuper)),
                    ButtonSegment(value: AdminRoleType.restaurant, label: Text(_kRestaurantRole)),
                  ],
                  selected: {_role},
                  onSelectionChanged: (s) => setState(() => _role = s.first),
                ),
                if (_role == AdminRoleType.restaurant) ...[
                  const SizedBox(height: 12),
                  _restaurantDropdown(),
                ],
                const SizedBox(height: 14),
                Text(_kHint,
                    style: nunito(size: 12, weight: FontWeight.w600, color: AppColors.textMuted, height: 1.4)),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(_error!, style: nunito(size: 13, weight: FontWeight.w700, color: AppColors.primary)),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: _saving ? null : () => Navigator.pop(context), child: const Text(_kCancel)),
        FilledButton(
          onPressed: _saving ? null : _save,
          style: FilledButton.styleFrom(backgroundColor: AppColors.green),
          child: _saving
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Text(_kSave),
        ),
      ],
    );
  }

  Widget _restaurantDropdown() {
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: c, width: w),
        );
    return DropdownButtonFormField<String>(
      initialValue: _restaurantId,
      isExpanded: true,
      style: nunito(size: 15, weight: FontWeight.w700, color: AppColors.textDark),
      decoration: InputDecoration(
        hintText: _kSelectRestaurant,
        hintStyle: nunito(size: 15, weight: FontWeight.w600, color: AppColors.textFaint),
        filled: true,
        fillColor: AppColors.screenBg,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: border(AppColors.divider),
        enabledBorder: border(AppColors.divider),
        focusedBorder: border(AppColors.primary, 1.6),
      ),
      items: [
        for (final r in widget.restaurants) DropdownMenuItem(value: r.id, child: Text(r.name)),
      ],
      onChanged: (v) => setState(() => _restaurantId = v),
    );
  }
}
