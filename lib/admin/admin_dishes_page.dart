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
import 'admin_app.dart';

class AdminDishesPage extends StatefulWidget {
  /// When set (restaurant-admin), the page is scoped to this restaurant: only
  /// its dishes show, the filter dropdown is hidden, and new dishes are created
  /// with this restaurant pre-assigned.
  final String? restaurantId;
  const AdminDishesPage({super.key, this.restaurantId});

  @override
  State<AdminDishesPage> createState() => _AdminDishesPageState();
}

class _AdminDishesPageState extends State<AdminDishesPage> {
  /// Super-admin filter by restaurant (null = all). Ignored when scoped.
  String? _filterRestaurantId;

  bool get _scoped => widget.restaurantId != null;

  // Cache the streams so setState (filter changes) doesn't re-subscribe.
  late final Stream<List<Restaurant>> _restaurantsStream;
  late final Stream<List<Dish>> _dishesStream;

  @override
  void initState() {
    super.initState();
    final repo = context.read<DishRepository>();
    _restaurantsStream = repo.watchRestaurants();
    _dishesStream = repo.watchDishes();
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.read<DishRepository>();
    final t = context.watch<LocaleProvider>().t;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: StreamBuilder<List<Restaurant>>(
          stream: _restaurantsStream,
          builder: (context, restSnap) {
            final restaurants = restSnap.data ?? const <Restaurant>[];
            final names = {for (final r in restaurants) r.id: r.name};
            // Drop a stale filter if that restaurant disappeared (only on real
            // data — a transient stream error must not reset a valid filter).
            if (restSnap.hasData &&
                _filterRestaurantId != null &&
                !names.containsKey(_filterRestaurantId)) {
              _filterRestaurantId = null;
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
                  child: Row(
                    children: [
                      Text(t.adminDishes, style: baloo(size: 26, weight: FontWeight.w800)),
                      const Spacer(),
                      FilledButton.icon(
                        onPressed: () =>
                            showDishDialog(context, repo, lockedRestaurantId: widget.restaurantId),
                        style: FilledButton.styleFrom(backgroundColor: AppColors.green),
                        icon: const Icon(Icons.add),
                        label: Text(t.adminNewDish),
                      ),
                    ],
                  ),
                ),
                if (!_scoped && restaurants.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: _restaurantFilter(restaurants, t),
                    ),
                  ),
                Expanded(
                  child: StreamBuilder<List<Dish>>(
                    stream: _dishesStream,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return _center(t.adminCouldntLoadDishes);
                      }
                      if (!snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator(color: AppColors.primary));
                      }
                      var dishes = snapshot.data!;
                      // Scoped → this restaurant only; else the super-admin filter.
                      final effectiveFilter = _scoped ? widget.restaurantId : _filterRestaurantId;
                      if (effectiveFilter != null) {
                        dishes = dishes.where((d) => d.restaurantId == effectiveFilter).toList();
                      }
                      if (dishes.isEmpty) return _center(t.adminNoDishes);
                      return ListView.separated(
                        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                        itemCount: dishes.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (_, i) => _DishRow(
                          dish: dishes[i],
                          repo: repo,
                          lockedRestaurantId: widget.restaurantId,
                          // Scoped view shows a single restaurant — no need to label each row.
                          restaurantName: _scoped ? '' : (names[dishes[i].restaurantId] ?? ''),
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

  Widget _restaurantFilter(List<Restaurant> restaurants, AppText t) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.screenBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.divider),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String?>(
          value: _filterRestaurantId,
          borderRadius: BorderRadius.circular(14),
          style: nunito(size: 14, weight: FontWeight.w700, color: AppColors.textDark),
          items: [
            DropdownMenuItem<String?>(value: null, child: Text(t.adminAllRestaurants)),
            for (final r in restaurants)
              DropdownMenuItem<String?>(value: r.id, child: Text(r.name)),
          ],
          onChanged: (v) => setState(() => _filterRestaurantId = v),
        ),
      ),
    );
  }

  Widget _center(String text) => Center(
        child: Text(text, style: nunito(size: 14, weight: FontWeight.w600, color: AppColors.textMuted)),
      );
}

class _DishRow extends StatelessWidget {
  final Dish dish;
  final DishRepository repo;
  final String restaurantName;
  final String? lockedRestaurantId;
  const _DishRow({
    required this.dish,
    required this.repo,
    this.restaurantName = '',
    this.lockedRestaurantId,
  });

  Future<void> _delete(BuildContext context) async {
    final t = context.read<LocaleProvider>().t;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t.adminDeleteDish),
        content: Text(t.adminRemoveFromMenu(dish.name)),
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
      await repo.deleteDish(dish.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<LocaleProvider>().t;
    final compact = MediaQuery.sizeOf(context).width < 700;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: softShadow(blur: 18, y: 8, opacity: 0.07),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: dish.color, borderRadius: BorderRadius.circular(14)),
            child: Text(dish.emoji, style: const TextStyle(fontSize: 26)),
          ),
          const SizedBox(width: 16),
          Expanded(child: compact ? _compactInfo() : _wideInfo()),
          IconButton(
            onPressed: () => showDishDialog(context, repo,
                existing: dish, lockedRestaurantId: lockedRestaurantId),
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

  // Wide: name/category, then rating and price as separate columns.
  Widget _wideInfo() {
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(dish.name,
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: baloo(size: 16, weight: FontWeight.w700)),
              Text(dish.category,
                  style: nunito(size: 12, weight: FontWeight.w700, color: AppColors.textMuted)),
              if (restaurantName.isNotEmpty)
                Text('🏪 $restaurantName',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: nunito(size: 11, weight: FontWeight.w700, color: AppColors.textFaint)),
            ],
          ),
        ),
        Expanded(
          child: Text('⭐ ${dish.rating}',
              style: nunito(size: 13, weight: FontWeight.w700, color: AppColors.textSoft)),
        ),
        SizedBox(
          width: 80,
          child: Text(money(dish.price),
              style: baloo(size: 16, weight: FontWeight.w800, color: AppColors.primary)),
        ),
      ],
    );
  }

  // Compact: rating + price stacked under the name so nothing overflows.
  Widget _compactInfo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(dish.name,
            maxLines: 1, overflow: TextOverflow.ellipsis, style: baloo(size: 15, weight: FontWeight.w700)),
        const SizedBox(height: 2),
        Row(
          children: [
            Text('${dish.category} · ⭐ ${dish.rating}',
                style: nunito(size: 12, weight: FontWeight.w700, color: AppColors.textMuted)),
            const SizedBox(width: 10),
            Text(money(dish.price),
                style: baloo(size: 14, weight: FontWeight.w800, color: AppColors.primary)),
          ],
        ),
        if (restaurantName.isNotEmpty)
          Text('🏪 $restaurantName',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: nunito(size: 11, weight: FontWeight.w700, color: AppColors.textFaint)),
      ],
    );
  }
}

/// Opens the add/edit dialog. [existing] null means "create". When
/// [lockedRestaurantId] is set (restaurant-admin), the restaurant is fixed and
/// its dropdown is hidden.
Future<void> showDishDialog(
  BuildContext context,
  DishRepository repo, {
  Dish? existing,
  String? lockedRestaurantId,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _DishDialog(repo: repo, existing: existing, lockedRestaurantId: lockedRestaurantId),
  );
}

class _DishDialog extends StatefulWidget {
  final DishRepository repo;
  final Dish? existing;
  final String? lockedRestaurantId;
  const _DishDialog({required this.repo, this.existing, this.lockedRestaurantId});

  @override
  State<_DishDialog> createState() => _DishDialogState();
}

class _DishDialogState extends State<_DishDialog> {
  late final bool _isNew = widget.existing == null;
  final _id = TextEditingController();
  final _name = TextEditingController();
  final _emoji = TextEditingController();
  final _category = TextEditingController();
  final _price = TextEditingController();
  final _rating = TextEditingController();
  final _description = TextEditingController();
  final _imageUrl = TextEditingController();
  final _color = TextEditingController(text: 'FFE0D2');
  final _uploader = ImageUploadService();
  late final Stream<List<Restaurant>> _restaurantsStream = widget.repo.watchRestaurants();
  String? _restaurantId;
  bool _saving = false;
  bool _uploading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final d = widget.existing;
    if (d != null) {
      _id.text = d.id;
      _name.text = d.name;
      _emoji.text = d.emoji;
      _category.text = d.category;
      _price.text = d.price.toString();
      _rating.text = d.rating.toString();
      _description.text = d.description;
      _imageUrl.text = d.imageUrl;
      _color.text = hexFromColor(d.color);
      _restaurantId = d.restaurantId.isNotEmpty ? d.restaurantId : null;
    }
    // Restaurant-admin: the restaurant is fixed, regardless of the existing dish.
    if (widget.lockedRestaurantId != null) _restaurantId = widget.lockedRestaurantId;
    // Live-refresh the preview when the URL changes (typed or uploaded).
    _imageUrl.addListener(_onImageChanged);
  }

  void _onImageChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _imageUrl.removeListener(_onImageChanged);
    _uploader.close();
    for (final c in [_id, _name, _emoji, _category, _price, _rating, _description, _imageUrl, _color]) {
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
    if (result == null || result.files.isEmpty) return; // cancelled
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
      _imageUrl.text = url; // the listener triggers the rebuild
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
    final price = double.tryParse(_price.text.trim().replaceAll(',', '.'));
    if (id.isEmpty || name.isEmpty || price == null) {
      setState(() => _error = t.adminValidationRequired);
      return;
    }
    if (_restaurantId == null || _restaurantId!.isEmpty) {
      setState(() => _error = t.adminSelectRestaurant);
      return;
    }
    final dish = Dish(
      id: id,
      name: name,
      emoji: _emoji.text.trim().isEmpty ? '🍽️' : _emoji.text.trim(),
      imageUrl: _imageUrl.text.trim(),
      color: colorFromHex(_color.text.trim()),
      price: price,
      rating: double.tryParse(_rating.text.trim().replaceAll(',', '.')) ?? 0,
      category: _category.text.trim(),
      description: _description.text.trim(),
      tags: widget.existing?.tags ?? const [],
      restaurantId: _restaurantId!, // guaranteed non-null by the check above
    );
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.repo.upsertDish(id, dish);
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
      title: Text(_isNew ? t.adminAddDish : t.adminEditDish, style: baloo(size: 20, weight: FontWeight.w800)),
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
              // Restaurant-admin: restaurant is fixed, so hide the picker.
              if (widget.lockedRestaurantId == null) ...[
                _restaurantDropdown(t),
                const SizedBox(height: 10),
              ],
              Row(children: [
                Expanded(child: AdminField(controller: _emoji, hint: t.adminHintEmoji)),
                const SizedBox(width: 10),
                Expanded(child: AdminField(controller: _category, hint: t.adminHintCategory)),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                    child: AdminField(
                        controller: _price,
                        hint: t.adminHintPrice,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true))),
                const SizedBox(width: 10),
                Expanded(
                    child: AdminField(
                        controller: _rating,
                        hint: t.adminHintRating,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true))),
              ]),
              const SizedBox(height: 10),
              AdminField(controller: _description, hint: t.adminHintDescription, maxLines: 3),
              const SizedBox(height: 10),
              _imageField(t),
              const SizedBox(height: 10),
              AdminField(controller: _color, hint: t.adminHintColor),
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

  Widget _restaurantDropdown(AppText t) {
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: c, width: w),
        );
    return StreamBuilder<List<Restaurant>>(
      stream: _restaurantsStream,
      builder: (context, snap) {
        final restaurants = snap.data ?? const <Restaurant>[];
        final ids = restaurants.map((r) => r.id).toSet();
        // If the selected restaurant was deleted, clear the selection so the
        // save-time required check catches it (not just the displayed value).
        if (snap.hasData && _restaurantId != null && !ids.contains(_restaurantId)) {
          _restaurantId = null;
        }
        // Keep the current value valid even before the stream resolves.
        final value = (_restaurantId != null && ids.contains(_restaurantId)) ? _restaurantId : null;
        return DropdownButtonFormField<String>(
          initialValue: value,
          isExpanded: true,
          style: nunito(size: 15, weight: FontWeight.w700, color: AppColors.textDark),
          decoration: InputDecoration(
            hintText: t.adminSelectRestaurant,
            hintStyle: nunito(size: 15, weight: FontWeight.w600, color: AppColors.textFaint),
            filled: true,
            fillColor: AppColors.screenBg,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: border(AppColors.divider),
            enabledBorder: border(AppColors.divider),
            focusedBorder: border(AppColors.primary, 1.6),
          ),
          items: [
            for (final r in restaurants)
              DropdownMenuItem<String>(value: r.id, child: Text(r.name)),
          ],
          onChanged: (v) => setState(() => _restaurantId = v),
        );
      },
    );
  }

  Widget _imageField(AppText t) {
    final url = _imageUrl.text.trim();
    // Only preview a plausible absolute http(s) URL, so we don't fire a network
    // request (and pollute imageCache) on every keystroke.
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
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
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
        decoration: BoxDecoration(color: AppColors.screenBg, borderRadius: BorderRadius.circular(14)),
        child: const Text('🍽️', style: TextStyle(fontSize: 30)),
      );
}
