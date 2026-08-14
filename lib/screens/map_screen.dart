import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../l10n/app_text.dart';
import '../providers/locale_provider.dart';
import '../services/location_service.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/pressable.dart';

/// Result of picking an address on the map.
class MapPickResult {
  final LatLng location;
  final String address;
  const MapPickResult(this.location, this.address);
}

/// Full-screen OpenStreetMap picker: a fixed centre pin, the user drags the map
/// beneath it, and the address updates when the map settles.
class MapScreen extends StatefulWidget {
  final LatLng? initial;
  const MapScreen({super.key, this.initial});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  static const LatLng _fallback = LatLng(41.3111, 69.2797); // Tashkent

  final MapController _mapController = MapController();
  final LocationService _service = LocationService();

  late LatLng _center = widget.initial ?? _fallback;
  String? _address;
  bool _loadingAddress = false;
  bool _resolving = true;
  LocationError? _permError;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    // Editing an existing pick — just geocode it, no permission needed.
    if (widget.initial != null) {
      setState(() => _resolving = false);
      _reverseGeocode(widget.initial!);
      return;
    }

    final result = await _service.getCurrentLocation();
    if (!mounted) return;
    switch (result) {
      case LocationSuccess(:final position):
        final ll = LatLng(position.latitude, position.longitude);
        setState(() => _resolving = false);
        _mapController.move(ll, 16);
        _reverseGeocode(ll);
      case LocationFailure(:final error):
        setState(() {
          _permError = error;
          _resolving = false;
        });
    }
  }

  void _onMapEvent(MapEvent event) {
    // Debounce: geocode only once the map has settled.
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      _reverseGeocode(_mapController.camera.center);
    });
  }

  Future<void> _reverseGeocode(LatLng ll) async {
    setState(() {
      _center = ll;
      _loadingAddress = true;
    });
    final address = await _service.addressFromLatLng(ll.latitude, ll.longitude);
    if (!mounted) return;
    setState(() {
      _address = address;
      _loadingAddress = false;
    });
  }

  Future<void> _recenter() async {
    final result = await _service.getCurrentLocation();
    if (!mounted) return;
    if (result is LocationSuccess) {
      _mapController.move(LatLng(result.position.latitude, result.position.longitude), 16);
    } else if (result is LocationFailure) {
      setState(() => _permError = result.error);
    }
  }

  String get _coordsFallback =>
      '${_center.latitude.toStringAsFixed(4)}, ${_center.longitude.toStringAsFixed(4)}';

  void _confirm() {
    Navigator.of(context).pop(MapPickResult(_center, _address ?? _coordsFallback));
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<LocaleProvider>().t;
    if (_permError != null) return _permissionStub(t);

    return Scaffold(
      backgroundColor: AppColors.screenBg,
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _center,
              initialZoom: 16,
              onMapEvent: _onMapEvent,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.asilbek.foodflow',
              ),
            ],
          ),

          // Fixed centre pin (tip points at the map centre).
          IgnorePointer(
            child: Center(
              child: Transform.translate(
                offset: const Offset(0, -22),
                child: const Icon(Icons.location_on, size: 46, color: AppColors.primary),
              ),
            ),
          ),

          // Back button.
          Positioned(
            top: 0,
            left: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: CircleIconButton(
                  glyph: '←',
                  color: AppColors.textDark,
                  onTap: () => Navigator.of(context).pop(),
                ),
              ),
            ),
          ),

          if (_resolving)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                child: Center(
                  child: Container(
                    margin: const EdgeInsets.only(top: 18),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: softShadow(blur: 16, y: 6, opacity: 0.12),
                    ),
                    child: Text(t.detectingLocation,
                        style: nunito(size: 12, weight: FontWeight.w700, color: AppColors.textSoft)),
                  ),
                ),
              ),
            ),

          // My-location FAB.
          Positioned(
            right: 20,
            bottom: 168,
            child: PressableScale(
              onTap: _recenter,
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: softShadow(blur: 18, y: 8, opacity: 0.16),
                ),
                child: const Icon(Icons.my_location, color: AppColors.primary),
              ),
            ),
          ),

          // Address card + confirm.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: softShadow(blur: 26, y: 12, opacity: 0.12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.location_on, color: AppColors.primary, size: 22),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _loadingAddress
                                ? Row(
                                    children: [
                                      const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                                      ),
                                      const SizedBox(width: 10),
                                      Text(t.detectingAddress,
                                          style: nunito(size: 13, weight: FontWeight.w700, color: AppColors.textMuted)),
                                    ],
                                  )
                                : Text(
                                    _address ?? t.dragMapToPick,
                                    style: nunito(size: 14, weight: FontWeight.w700, color: AppColors.textDark),
                                  ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    PressableScale(
                      onTap: _confirm,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(999),
                          boxShadow: [
                            BoxShadow(color: AppColors.primary.withValues(alpha: 0.34), blurRadius: 22, offset: const Offset(0, 12)),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: Text(t.confirmAddress,
                            style: baloo(size: 17, weight: FontWeight.w800, color: Colors.white)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _permissionStub(AppText t) {
    final serviceOff = _permError == LocationError.serviceDisabled;
    final title = serviceOff ? t.locationOffTitle : t.locationDeniedTitle;
    final message = serviceOff ? t.locationOffHint : t.locationDeniedHint;

    return Scaffold(
      backgroundColor: AppColors.screenBg,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: CircleIconButton(
                  glyph: '←',
                  color: AppColors.textDark,
                  onTap: () => Navigator.of(context).pop(),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 34),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('📍', style: TextStyle(fontSize: 64)),
                    const SizedBox(height: 14),
                    Text(title, textAlign: TextAlign.center, style: baloo(size: 22, weight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    Text(message,
                        textAlign: TextAlign.center,
                        style: nunito(size: 14, weight: FontWeight.w600, color: AppColors.textMuted, height: 1.4)),
                    const SizedBox(height: 22),
                    PressableScale(
                      onTap: () => serviceOff ? Geolocator.openLocationSettings() : Geolocator.openAppSettings(),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(999),
                          boxShadow: [
                            BoxShadow(color: AppColors.primary.withValues(alpha: 0.34), blurRadius: 22, offset: const Offset(0, 12)),
                          ],
                        ),
                        child: Text(t.openSettings,
                            style: baloo(size: 15, weight: FontWeight.w700, color: Colors.white)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
