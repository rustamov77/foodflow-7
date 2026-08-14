import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/location_service.dart';

/// The user's current delivery address — shared by the Home header and
/// Checkout. Auto-detects on first run and persists the last choice.
class LocationProvider extends ChangeNotifier {
  LocationProvider(this._prefs, {LocationService? service})
      : _service = service ?? LocationService() {
    _load();
  }

  static const String _addrKey = 'buttercup.address';
  static const String _latKey = 'buttercup.lat';
  static const String _lngKey = 'buttercup.lng';

  final SharedPreferences? _prefs;
  final LocationService _service;

  String? _address;
  double? _lat;
  double? _lng;
  bool _loading = false;

  String? get address => _address;
  double? get lat => _lat;
  double? get lng => _lng;
  bool get loading => _loading;
  bool get hasLocation => _lat != null && _lng != null;

  void _load() {
    _address = _prefs?.getString(_addrKey);
    _lat = _prefs?.getDouble(_latKey);
    _lng = _prefs?.getDouble(_lngKey);
    // Nothing saved yet — try to detect the current location once.
    if (_address == null) detectCurrentLocation();
  }

  /// Detects the device location and reverse-geocodes it. Silently no-ops on
  /// failure (e.g. permission denied) — the UI then shows "выберите адрес".
  Future<void> detectCurrentLocation() async {
    _loading = true;
    notifyListeners();
    final result = await _service.getCurrentLocation();
    if (result is LocationSuccess) {
      final p = result.position;
      final address = await _service.addressFromLatLng(p.latitude, p.longitude);
      _set(p.latitude, p.longitude, address);
    } else {
      _loading = false;
      notifyListeners();
    }
  }

  /// Sets an address picked manually on the map.
  void setManual({required double lat, required double lng, required String address}) {
    _set(lat, lng, address);
  }

  void _set(double lat, double lng, String address) {
    _lat = lat;
    _lng = lng;
    _address = address;
    _loading = false;
    _prefs?.setString(_addrKey, address);
    _prefs?.setDouble(_latKey, lat);
    _prefs?.setDouble(_lngKey, lng);
    notifyListeners();
  }
}
