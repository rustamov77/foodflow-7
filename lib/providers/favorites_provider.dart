import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Owns the set of favourited dish ids and persists it.
class FavoritesProvider extends ChangeNotifier {
  FavoritesProvider(this._prefs) {
    _load();
  }

  static const String _key = 'buttercup.fav';
  final SharedPreferences? _prefs;
  final Map<String, bool> _fav = {};

  bool isFav(String id) => _fav[id] ?? false;

  /// Currently favourited ids (mainly for testing / inspection).
  Set<String> get favorites =>
      _fav.entries.where((e) => e.value).map((e) => e.key).toSet();

  void toggle(String id) {
    _fav[id] = !(_fav[id] ?? false);
    _save();
    notifyListeners();
  }

  void _load() {
    final ids = _prefs?.getStringList(_key);
    if (ids == null) return;
    for (final id in ids) {
      _fav[id] = true;
    }
  }

  void _save() {
    _prefs?.setStringList(_key, favorites.toList());
  }
}
