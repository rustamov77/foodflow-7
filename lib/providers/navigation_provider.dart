import 'package:flutter/material.dart';

enum Screen {
  home,
  cart,
  checkout,
  tracking,
  profile,
  history,
}

/// Owns which of the tab-level screens is showing. The dish detail is a pushed
/// route (see DishDetailScreen), and order tracking lives in OrdersProvider.
class NavigationProvider extends ChangeNotifier {
  Screen _screen = Screen.home;

  Screen get screen => _screen;

  bool get showNav =>
      _screen == Screen.home ||
      _screen == Screen.cart ||
      _screen == Screen.tracking ||
      _screen == Screen.history ||
      _screen == Screen.profile;

  void go(Screen s) {
    _screen = s;
    notifyListeners();
  }

  void openTracking() {
    _screen = Screen.tracking;
    notifyListeners();
  }

  void openHistory() {
    _screen = Screen.history;
    notifyListeners();
  }
}
