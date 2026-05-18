import 'package:flutter/material.dart';
import '../api/api.dart';

class WishlistContext extends ChangeNotifier {
  List<dynamic> _items = [];
  List<Map<String, dynamic>> _wishlistGroups = [];
  bool _isLoading = false;
  bool _isCreateWishlistModalOpen = false;

  List<dynamic> get items => _items;
  List<Map<String, dynamic>> get wishlistGroups => _wishlistGroups;
  bool get isLoading => _isLoading;
  int get count => _items.length;
  bool get isCreateWishlistModalOpen => _isCreateWishlistModalOpen;

  void setIsCreateWishlistModalOpen(bool open) {
    _isCreateWishlistModalOpen = open;
    notifyListeners();
  }

  Future<void> fetchWishlist() async {
    _isLoading = true;
    notifyListeners();
    try {
      final res = await Api.get('/api/wishlist');
      if (res != null && res['success'] == true) {
        _items = res['data']['items'] ?? [];
        _groupItems();
      } else {
        _items = [];
        _wishlistGroups = [];
      }
    } catch (e) {
      debugPrint("Fetch wishlist error: $e");
      _items = [];
      _wishlistGroups = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _groupItems() {
    final Map<String, List<dynamic>> grouped = {};
    for (var item in _items) {
      final label = item['wishlistLabel'] ?? "My Shopping List";
      if (!grouped.containsKey(label)) {
        grouped[label] = [];
      }
      grouped[label]!.add(item);
    }

    _wishlistGroups = grouped.entries.map((e) => <String, dynamic>{
      "key": e.key.toLowerCase().replaceAll(' ', '_'),
      "label": e.key,
      "items": e.value,
    }).toList();
  }

  bool isInWishlist(String productId) {
    return _items.any((item) => item['_id']?.toString() == productId);
  }

  Future<Map<String, dynamic>> toggleWishlist(String productId, {String? label}) async {
    try {
      final res = await Api.post('/api/wishlist/toggle', {
        "productId": productId,
        "wishlistLabel": label,
      });
      if (res != null && res['success'] == true) {
        await fetchWishlist();
        return {"success": true, "message": res['message']};
      }
      return {"success": false, "message": res?['message'] ?? "Failed to toggle wishlist"};
    } catch (e) {
      return {"success": false, "message": e.toString()};
    }
  }

  Future<bool> renameWishlistGroup(String oldName, String newName, List<String> itemIds) async {
    try {
      // Assuming backend has an endpoint for this, or we update items individually
      // For now, following the React logic pattern of bulk updating or specialized endpoint
      final res = await Api.put('/api/wishlist/rename-group', {
        "oldLabel": oldName,
        "newLabel": newName,
        "itemIds": itemIds,
      });
      if (res != null && res['success'] == true) {
        await fetchWishlist();
        return true;
      }
    } catch (e) {
      debugPrint("Rename group error: $e");
    }
    return false;
  }

  Future<bool> deleteWishlistGroup(String name, List<String> itemIds) async {
    try {
      final res = await Api.post('/api/wishlist/delete-group', {
        "label": name,
        "itemIds": itemIds,
      });
      if (res != null && res['success'] == true) {
        await fetchWishlist();
        return true;
      }
    } catch (e) {
      debugPrint("Delete group error: $e");
    }
    return false;
  }

  Future<void> clearWishlist() async {
    try {
      await Api.delete('/api/wishlist/clear');
      _items = [];
      _wishlistGroups = [];
      notifyListeners();
    } catch (e) {
      debugPrint("Clear wishlist error: $e");
    }
  }
}
