import 'package:flutter/material.dart';
import '../api/api.dart';

class AllBusinessesProvider extends ChangeNotifier {
  List data = [];
  bool isLoading = true;

  List heroBanners = [];
  List quickActions = [];
  List groceryOffers = [];
  List products = [];

  Future<void> fetchBusinesses() async {
    isLoading = true;
    notifyListeners();

    try {
      final res = await Api.get("/api/restaurants/public/all");
      
      if (res is List) {
        data = res;
      } else if (res is Map && res['data'] is List) {
        data = res['data'];
      } else {
        data = [];
      }

      /// mimic React logic
      heroBanners = data.take(5).toList();

      quickActions = [
        {"key": "grocery", "label": "Grocery"},
        {"key": "pharmacy", "label": "Medicine"},
        {"key": "restaurant", "label": "Food"},
        {"key": "cloth", "label": "Fashion"},
      ];

      groceryOffers = data.take(6).toList();
    } catch (e) {
      data = [];
    }

    isLoading = false;
    notifyListeners();
  }
}
