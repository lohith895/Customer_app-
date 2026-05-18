import 'package:flutter/material.dart';

class CartContext extends ChangeNotifier {
  int cartCount = 0;

  void setCartCount(int value) {
    cartCount = value;
    notifyListeners();
  }
}
