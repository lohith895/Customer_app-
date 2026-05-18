import 'package:flutter/material.dart';

class NavUtils {
  static DateTime? _lastNavigated;

  /// Pushes a named route with built-in 600ms debouncing to prevent double pushes from fast taps.
  static void pushNamedDebounced(BuildContext context, String routeName, {Object? arguments}) {
    final now = DateTime.now();
    if (_lastNavigated != null && now.difference(_lastNavigated!) < const Duration(milliseconds: 600)) {
      debugPrint("🚫 Navigation throttled to prevent double push for: $routeName");
      return;
    }
    _lastNavigated = now;
    Navigator.pushNamed(context, routeName, arguments: arguments);
  }
}
