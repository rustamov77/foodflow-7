import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models.dart';

/// Owns the user's saved (mock) payment methods and the selected one, persisting
/// to SharedPreferences. There is always an un-removable "Cash on delivery"
/// method. No real processing happens — and the full card number / CVV are
/// never stored, only brand + last4 + expiry.
class PaymentProvider extends ChangeNotifier {
  PaymentProvider(this._prefs) {
    _load();
  }

  static const String _methodsKey = 'buttercup.paymentMethods';
  static const String _selectedKey = 'buttercup.paymentSelected';
  final SharedPreferences? _prefs;

  final List<PaymentMethod> _methods = [];
  String _selectedId = PaymentMethod.cash.id;

  /// Read-only view. The first entries are always the built-in rails
  /// (Cash on delivery, Payme, Click), followed by saved cards.
  List<PaymentMethod> get methods => List.unmodifiable(_methods);
  String get selectedId => _selectedId;

  PaymentMethod get selected {
    for (final m in _methods) {
      if (m.id == _selectedId) return m;
    }
    // Never throw if the list is momentarily empty (e.g. after a hot reload):
    // fall back to the first method, or the always-valid cash method.
    return _methods.isNotEmpty ? _methods.first : PaymentMethod.cash;
  }

  void _load() {
    // Cash + the gateways are always present and always first; none of them are
    // persisted (they carry no card data), so they're re-added on every load.
    _methods
      ..clear()
      ..add(PaymentMethod.cash)
      ..add(PaymentMethod.payme)
      ..add(PaymentMethod.click);

    final raw = _prefs?.getString(_methodsKey);
    if (raw != null) {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        _methods.addAll(decoded
            .map((e) => PaymentMethod.fromJson(Map<String, dynamic>.from(e as Map)))
            .where((m) => m.type == PaymentType.card));
      } catch (_) {
        // Corrupt payload — ignore and keep just cash.
      }
    }

    final savedSel = _prefs?.getString(_selectedKey);
    if (savedSel != null && _methods.any((m) => m.id == savedSel)) {
      _selectedId = savedSel;
    }
  }

  // Persist only cards; cash is re-added on every load. CVV / full PAN are
  // never part of a PaymentMethod, so they can't leak here.
  void _saveMethods() {
    final cards = _methods.where((m) => m.type == PaymentType.card).map((m) => m.toJson()).toList();
    _prefs?.setString(_methodsKey, jsonEncode(cards));
  }

  void _saveSelected() => _prefs?.setString(_selectedKey, _selectedId);

  /// Adds a card and selects it. [brand] is derived by the caller (Visa /
  /// Mastercard / Card); [last4] and [expiry] ('MM/YY') are display-only.
  void addCard({required String brand, required String last4, required String expiry}) {
    // Re-adding an identical card just re-selects it instead of duplicating.
    final existing = _methods.indexWhere(
        (m) => m.type == PaymentType.card && m.last4 == last4 && m.expiry == expiry);
    if (existing >= 0) {
      _selectedId = _methods[existing].id;
      _saveSelected();
      notifyListeners();
      return;
    }
    final method = PaymentMethod(
      id: 'card_${DateTime.now().microsecondsSinceEpoch}',
      type: PaymentType.card,
      brand: brand,
      last4: last4,
      expiry: expiry,
    );
    _methods.add(method);
    _selectedId = method.id;
    _saveMethods();
    _saveSelected();
    notifyListeners();
  }

  /// Removes a card. Cash can never be removed.
  void removeCard(String id) {
    final index = _methods.indexWhere((m) => m.id == id);
    if (index < 0 || _methods[index].type == PaymentType.cash) return;
    _methods.removeAt(index);
    if (_selectedId == id) {
      _selectedId = _methods.first.id; // fall back to cash
      _saveSelected();
    }
    _saveMethods();
    notifyListeners();
  }

  void select(String id) {
    if (_selectedId == id || !_methods.any((m) => m.id == id)) return;
    _selectedId = id;
    _saveSelected();
    notifyListeners();
  }
}
