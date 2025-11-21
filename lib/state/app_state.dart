import 'package:flutter/foundation.dart';

/// État ultra simple (pas encore branché à un provider).
class AppState extends ChangeNotifier {
  bool _loggedIn = false;

  bool get loggedIn => _loggedIn;

  void setLoggedIn(bool v) {
    if (v == _loggedIn) return;
    _loggedIn = v;
    notifyListeners();
  }
}
