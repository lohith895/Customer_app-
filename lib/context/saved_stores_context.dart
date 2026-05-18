import 'package:flutter/material.dart';
import '../api/api.dart';

class SavedStoresContext extends ChangeNotifier {
  List<dynamic> _savedStores = [];
  bool _isLoading = false;

  List<dynamic> get savedStores => _savedStores;
  bool get isLoading => _isLoading;

  bool isStoreSaved(String storeId) {
    return _savedStores.any((store) => (store['_id'] ?? store['id'] ?? '').toString() == storeId);
  }

  Future<void> fetchSavedStores() async {
    _isLoading = true;
    notifyListeners();
    try {
      final res = await Api.get('/api/saved-stores');
      if (res != null && res['success'] == true) {
        _savedStores = res['data'] ?? [];
      }
    } catch (e) {
      debugPrint("Fetch saved stores error: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> removeSavedStore(String storeId) async {
    try {
      final res = await Api.delete('/api/saved-stores/$storeId');
      if (res != null && res['success'] == true) {
        _savedStores.removeWhere((store) => store['_id'] == storeId);
        notifyListeners();
      }
    } catch (e) {
      debugPrint("Remove saved store error: $e");
    }
  }

  Future<void> toggleSavedStore(dynamic store) async {
    final String storeId = store['_id'] ?? store['id'] ?? '';
    if (isStoreSaved(storeId)) {
      await removeSavedStore(storeId);
    } else {
      try {
        final res = await Api.post('/api/saved-stores', {"storeId": storeId});
        if (res != null && res['success'] == true) {
          await fetchSavedStores();
        }
      } catch (e) {
        debugPrint("Toggle saved store error: $e");
      }
    }
  }
}
