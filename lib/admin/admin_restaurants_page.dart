import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_text.dart';
import '../models.dart';
import '../providers/locale_provider.dart';
import '../services/dish_repository.dart';
import '../services/image_upload_service.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'admin_app.dart';

class AdminRestaurantsPage extends StatelessWidget {
  const AdminRestaurantsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = context.read<DishRepository>();
    final t = context.watch<LocaleProvider>().t;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
              child: Row(
                children: [
                  Text(t.adminRestaurants, style: baloo(size: 26, weight: FontWeight.w800)),
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: () => showRestaurantDialog(context, repo),
                    style: FilledButton.styleFrom(backgroundColor: AppColors.green),
                    icon: const Icon(Icons.add),
                    label: Text(t.adminNewRestaurant),
                  ),
                ],
              ),
            ),
            Expanded(
              child: StreamBuilder<List<Restaurant>>(
                stream: repo.watchRestaurants(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return _center(t.adminCouldntLoadRestaurants);
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator(color: AppColors.primary));
                  }
                  final restaurants = snapshot.data!;
                  if (restaurants.isEmpty) return _center(t.adminNoRestaurants);
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                    itemCount: restaurants.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) => _RestaurantRow(restaurant: restaurants[i], repo: repo),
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

class _RestaurantRow extends StatelessWidget {
  final Restaurant restaurant;
  final DishRepository repo;
  const _RestaurantRow({required this.restaurant, required this.repo});

  Future<void> _delete(BuildContext context) async {
    final t = context.read<LocaleProvider>().t;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t.adminDeleteRestaurant),
        content: Text(t.adminRemoveRestaurant(restaurant.name)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t.adminCancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(t.adminDelete),
          ),
        ],
      ),
    );
    if (ok == true) {
      await repo.deleteRestaurant(restaurant.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<LocaleProvider>().t;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: softShadow(blur: 18, y: 8, opacity: 0.07),
      ),
      child: Row(
        children: [
          Opacity(
            opacity: restaurant.isOpen ? 1 : 0.5,
            child: Container(
              width: 52,
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: restaurant.color, shape: BoxShape.circle),
              child: RestaurantLogo(restaurant: restaurant, size: 52, emojiSize: 26),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(restaurant.name,
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: baloo(size: 16, weight: FontWeight.w700)),
                Text('⭐ ${restaurant.rating} · ${restaurant.deliveryTimeLabel}',
                    style: nunito(size: 12, weight: FontWeight.w700, color: AppColors.textMuted)),
                if (restaurant.categories.isNotEmpty)
                  Text(restaurant.categories.join(', '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: nunito(size: 12, weight: FontWeight.w600, color: AppColors.textFaint)),
              ],
            ),
          ),
          _openBadge(restaurant.isOpen, t),
          const SizedBox(width: 4),
          IconButton(
            onPressed: () => showRestaurantDialog(context, repo, existing: restaurant),
            icon: const Icon(Icons.edit_outlined, color: AppColors.textSoft),
            tooltip: t.adminEdit,
          ),
          IconButton(
            onPressed: () => _delete(context),
            icon: const Icon(Icons.delete_outline, color: AppColors.primary),
            tooltip: t.adminDelete,
          ),
        ],
      ),
    );
  }

  Widget _openBadge(bool isOpen, AppText t) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isOpen ? AppColors.green.withValues(alpha: 0.14) : AppColors.peach,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(isOpen ? t.open : t.closed,
          style: nunito(
              size: 12,
              weight: FontWeight.w800,
              color: isOpen ? AppColors.green : AppColors.primary)),
    );
  }
}

/// Opens the add/edit dialog. [existing] null means "create".
Future<void> showRestaurantDialog(BuildContext context, DishRepository repo, {Restaurant? existing}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _RestaurantDialog(repo: repo, existing: existing),
  );
}

/// Restaurant-admin view: their single restaurant with an Edit button (reuses
/// [showRestaurantDialog], so id can't change and there's no delete).
class AdminMyRestaurantPage extends StatefulWidget {
  final String restaurantId;
  const AdminMyRestaurantPage({super.key, required this.restaurantId});

  @override
  State<AdminMyRestaurantPage> createState() => _AdminMyRestaurantPageState();
}

class _AdminMyRestaurantPageState extends State<AdminMyRestaurantPage> {
  late final Stream<Restaurant?> _stream;

  @override
  void initState() {
    super.initState();
    _stream = context.read<DishRepository>().watchRestaurant(widget.restaurantId);
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.read<DishRepository>();
    final t = context.watch<LocaleProvider>().t;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: StreamBuilder<Restaurant?>(
          stream: _stream,
          builder: (context, snap) {
            if (!snap.hasData && snap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(color: AppColors.primary));
            }
            final r = snap.data;
            if (r == null) {
              return Center(
                child: Text('Your restaurant was not found.',
                    style: nunito(size: 14, weight: FontWeight.w600, color: AppColors.textMuted)),
              );
            }
            final feeText = r.freeDelivery ? t.free : money(r.deliveryFee);
            return ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Text('My Restaurant', style: baloo(size: 26, weight: FontWeight.w800)),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: softShadow(blur: 18, y: 8, opacity: 0.07),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Opacity(
                            opacity: r.isOpen ? 1 : 0.5,
                            child: Container(
                              width: 72,
                              height: 72,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(color: r.color, shape: BoxShape.circle),
                              child: RestaurantLogo(restaurant: r, size: 72, emojiSize: 34),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(r.name, style: baloo(size: 20, weight: FontWeight.w800)),
                                const SizedBox(height: 4),
                                Text('⭐ ${r.rating} · 🕒 ${r.deliveryTimeLabel} · 🛵 $feeText',
                                    style: nunito(size: 13, weight: FontWeight.w700, color: AppColors.textMuted)),
                              ],
                            ),
                          ),
                          _openBadgeStatic(r.isOpen, t),
                        ],
                      ),
                      if (r.categories.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text(r.categories.join(', '),
                            style: nunito(size: 13, weight: FontWeight.w700, color: AppColors.textSoft)),
                      ],
                      if (r.description.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(r.description,
                            style: nunito(size: 14, weight: FontWeight.w600, color: AppColors.textBody, height: 1.5)),
                      ],
                      const SizedBox(height: 18),
                      Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton.icon(
                          onPressed: () => showRestaurantDialog(context, repo, existing: r),
                          style: FilledButton.styleFrom(backgroundColor: AppColors.green),
                          icon: const Icon(Icons.edit_outlined),
                          label: Text(t.adminEdit),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _openBadgeStatic(bool isOpen, AppText t) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isOpen ? AppColors.green.withValues(alpha: 0.14) : AppColors.peach,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(isOpen ? t.open : t.closed,
          style: nunito(
              size: 12, weight: FontWeight.w800, color: isOpen ? AppColors.green : AppColors.primary)),
    );
  }
}

class _RestaurantDialog extends StatefulWidget {
  final DishRepository repo;
  final Restaurant? existing;
  const _RestaurantDialog({required this.repo, this.existing});

  @override
  State<_RestaurantDialog> createState() => _RestaurantDialogState();
}

class _RestaurantDialogState extends State<_RestaurantDialog> {
  late final bool _isNew = widget.existing == null;
  final _id = TextEditingController();
  final _name = TextEditingController();
  final _emoji = TextEditingController();
  final _rating = TextEditingController();
  final _deliveryTime = TextEditingController();
  final _deliveryFee = TextEditingController();
  final _categories = TextEditingController();
  final _description = TextEditingController();
  final _imageUrl = TextEditingController();
  final _color = TextEditingController(text: 'FFE0D2');
  final _uploader = ImageUploadService();
  bool _isOpen = true;
  bool _saving = false;
  bool _uploading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final r = widget.existing;
    if (r != null) {
      _id.text = r.id;
      _name.text = r.name;
      _emoji.text = r.emoji;
      _rating.text = r.rating.toString();
      _deliveryTime.text = r.deliveryTimeLabel;
      _deliveryFee.text = r.deliveryFee.toString();
      _categories.text = r.categories.join(', ');
      _description.text = r.description;
      _imageUrl.text = r.imageUrl;
      _color.text = hexFromColor(r.color);
      _isOpen = r.isOpen;
    }
    _imageUrl.addListener(_onImageChanged);
  }

  void _onImageChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _imageUrl.removeListener(_onImageChanged);
    _uploader.close();
    for (final c in [
      _id,
      _name,
      _emoji,
      _rating,
      _deliveryTime,
      _deliveryFee,
      _categories,
      _description,
      _imageUrl,
      _color
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickAndUpload() async {
    final t = context.read<LocaleProvider>().t;
    setState(() => _error = null);
    FilePickerResult? result;
    try {
      result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['png', 'jpg', 'jpeg', 'webp'],
      );
    } catch (_) {
      if (mounted) setState(() => _error = t.adminCouldNotOpenPicker);
      return;
    }
    if (result == null || result.files.isEmpty) return;
    if (!mounted) return;

    final file = result.files.first;
    final Uint8List bytes;
    try {
      bytes = await file.readAsBytes();
    } catch (_) {
      if (mounted) setState(() => _error = t.adminCouldNotReadFile);
      return;
    }
    if (!mounted) return;

    setState(() => _uploading = true);
    try {
      final url = await _uploader.uploadImage(bytes, filename: file.name);
      if (!mounted) return;
      _imageUrl.text = url;
      setState(() => _uploading = false);
    } on ImageUploadException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _uploading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _uploading = false;
      });
    }
  }

  Future<void> _save() async {
    final t = context.read<LocaleProvider>().t;
    final id = _id.text.trim();
    final name = _name.text.trim();
    if (id.isEmpty || name.isEmpty) {
      setState(() => _error = t.adminRestaurantValidation);
      return;
    }
    final categories = _categories.text
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    final restaurant = Restaurant(
      id: id,
      name: name,
      emoji: _emoji.text.trim().isEmpty ? '🍴' : _emoji.text.trim(),
      imageUrl: _imageUrl.text.trim(),
      color: colorFromHex(_color.text.trim()),
      rating: double.tryParse(_rating.text.trim().replaceAll(',', '.')) ?? 0,
      deliveryTimeLabel: _deliveryTime.text.trim(),
      deliveryFee: double.tryParse(_deliveryFee.text.trim().replaceAll(',', '.')) ?? 0,
      categories: categories,
      description: _description.text.trim(),
      isOpen: _isOpen,
    );
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.repo.upsertRestaurant(id, restaurant);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = '$e'.contains('permission-denied') ? t.adminPermissionDenied : '$e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<LocaleProvider>().t;
    return AlertDialog(
      title: Text(_isNew ? t.adminAddRestaurant : t.adminEditRestaurant,
          style: baloo(size: 20, weight: FontWeight.w800)),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AdminField(controller: _id, hint: t.adminHintId, enabled: _isNew),
                const SizedBox(height: 10),
                AdminField(controller: _name, hint: t.adminHintName),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(child: AdminField(controller: _emoji, hint: t.adminHintEmoji)),
                  const SizedBox(width: 10),
                  Expanded(
                      child: AdminField(
                          controller: _rating,
                          hint: t.adminHintRating,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true))),
                ]),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(child: AdminField(controller: _deliveryTime, hint: t.adminHintDeliveryTime)),
                  const SizedBox(width: 10),
                  Expanded(
                      child: AdminField(
                          controller: _deliveryFee,
                          hint: t.adminHintDeliveryFee,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true))),
                ]),
                const SizedBox(height: 10),
                AdminField(controller: _categories, hint: t.adminHintCategories),
                const SizedBox(height: 10),
                AdminField(controller: _description, hint: t.adminHintDescription, maxLines: 3),
                const SizedBox(height: 10),
                _imageField(t),
                const SizedBox(height: 10),
                AdminField(controller: _color, hint: t.adminHintColor),
                const SizedBox(height: 6),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeThumbColor: AppColors.green,
                  value: _isOpen,
                  onChanged: (v) => setState(() => _isOpen = v),
                  title: Text(t.adminOpenForOrders,
                      style: nunito(size: 14, weight: FontWeight.w700, color: AppColors.textDark)),
                ),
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
            onPressed: (_saving || _uploading) ? null : () => Navigator.pop(context),
            child: Text(t.adminCancel)),
        FilledButton(
          onPressed: (_saving || _uploading) ? null : _save,
          style: FilledButton.styleFrom(backgroundColor: AppColors.green),
          child: _saving
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : Text(_isNew ? t.adminAdd : t.adminSave),
        ),
      ],
    );
  }

  Widget _imageField(AppText t) {
    final url = _imageUrl.text.trim();
    final showPreview = url.startsWith('http') && (Uri.tryParse(url)?.hasAbsolutePath ?? false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: AdminField(controller: _imageUrl, hint: t.adminHintImageUrl)),
            const SizedBox(width: 10),
            SizedBox(
              height: 50,
              child: OutlinedButton.icon(
                onPressed: _uploading ? null : _pickAndUpload,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary, width: 1.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                ),
                icon: _uploading
                    ? const SizedBox(
                        width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary))
                    : const Icon(Icons.upload_rounded, size: 18),
                label: Text(t.adminUpload, style: nunito(size: 14, weight: FontWeight.w800, color: AppColors.primary)),
              ),
            ),
          ],
        ),
        if (showPreview) ...[
          const SizedBox(height: 10),
          ClipOval(
            child: Image.network(
              url,
              width: 80,
              height: 80,
              fit: BoxFit.cover,
              webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
              loadingBuilder: (_, child, progress) => progress == null ? child : _previewPlaceholder(),
              errorBuilder: (_, _, _) => _previewPlaceholder(),
            ),
          ),
        ],
      ],
    );
  }

  Widget _previewPlaceholder() => Container(
        width: 80,
        height: 80,
        alignment: Alignment.center,
        decoration: const BoxDecoration(color: AppColors.screenBg, shape: BoxShape.circle),
        child: const Text('🍴', style: TextStyle(fontSize: 30)),
      );
}
