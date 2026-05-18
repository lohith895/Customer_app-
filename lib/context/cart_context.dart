import 'package:flutter/material.dart';
import '../api/api.dart';

class CartContext extends ChangeNotifier {
  List<dynamic> _carts = [];
  bool _isLoading = false;
  List<dynamic> get carts => _carts;
  bool get isLoading => _isLoading;

  int get cartCount {
    int total = 0;
    for (var cart in _carts) {
      if (cart is Map) {
        final items = cart['items'] as List? ?? [];
        total += items.fold(0, (sum, item) => sum + ((item is Map ? (item['quantity'] as num?)?.toInt() ?? 0 : 0)));
      }
    }
    return total;
  }
  
  int get totalItems => cartCount;
  
  double get totalAmount {
    double total = 0.0;
    for (var cart in _carts) {
      if (cart is Map) {
        // ✅ PREFER BACKEND TOTALS
        if (cart['totals'] != null && cart['totals']['total'] != null) {
          total += (double.tryParse(cart['totals']['total'].toString()) ?? 0.0);
        } else {
          // Fallback manual calculation
          final items = cart['items'] as List? ?? [];
          total += items.fold(0.0, (sum, item) {
            if (item is! Map) return sum;
            // Always multiply unit price by quantity for consistency
            final double price = double.tryParse(item['unitPrice']?.toString() ?? item['totalPrice']?.toString() ?? "0") ?? 0.0;
            final double qty = (item['quantity'] as num?)?.toDouble() ?? 1.0;
            return sum + (price * qty);
          });
        }
      }
    }
    return total;
  }

  String? get restaurantId => _carts.isNotEmpty && _carts[0] is Map ? _carts[0]['restaurantId']?.toString() : null;
  String? get restaurantName => _carts.isNotEmpty && _carts[0] is Map ? _carts[0]['restaurantName'] : null;

  Future<void> fetchCart() async {
    _isLoading = true;
    notifyListeners();
    try {
      final res = await Api.get('/api/cart');
      if (res != null) {
        if (res is List) {
          _carts = res;
        } else if (res is Map && res['success'] == true) {
          final data = res['data'];
          _carts = data is List ? data : (data != null ? [data] : []);
        } else if (res is Map && res['data'] != null) {
          final data = res['data'];
          _carts = data is List ? data : [data];
        } else if (res is Map && res['items'] != null) {
          _carts = [res];
        } else {
          _carts = [];
        }
      } else {
        _carts = [];
      }
    } catch (e) {
      debugPrint("Fetch cart error: $e");
      _carts = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  String? _normalizeId(dynamic val) {
    if (val == null) return null;
    if (val is String) return val == "[object Object]" ? null : val;
    if (val is Map) {
      return (val['_id'] ?? val['id'] ?? val['\$oid'])?.toString();
    }
    return val.toString();
  }

  bool isInCart(String productId) {
    final targetId = _normalizeId(productId);
    for (var cart in _carts) {
      if (cart is Map) {
        final items = cart['items'] as List? ?? [];
        if (items.any((item) => _normalizeId(item['itemId']) == targetId)) return true;
      }
    }
    return false;
  }

  int getItemQuantity(String productId) {
    final targetId = _normalizeId(productId);
    for (var cart in _carts) {
      if (cart is Map) {
        final items = cart['items'] as List? ?? [];
        final item = items.firstWhere((item) => _normalizeId(item['itemId']) == targetId, orElse: () => null);
        if (item != null) return (item['quantity'] as num?)?.toInt() ?? 0;
      }
    }
    return 0;
  }

  String? getCartItemId(String productId) {
    final targetId = _normalizeId(productId);
    for (var cart in _carts) {
      if (cart is Map) {
        final items = cart['items'] as List? ?? [];
        final item = items.firstWhere((item) => _normalizeId(item['itemId']) == targetId, orElse: () => null);
        if (item != null) return _normalizeId(item['_id'] ?? item['cartItemId']);
      }
    }
    return null;
  }

  Map<String, dynamic>? getCartItem(String productId) {
    final targetId = _normalizeId(productId);
    for (var cart in _carts) {
      if (cart is Map) {
        final items = cart['items'] as List? ?? [];
        final item = items.firstWhere((item) => _normalizeId(item['itemId']) == targetId, orElse: () => null);
        if (item != null) return Map<String, dynamic>.from(item);
      }
    }
    return null;
  }

  Future<Map<String, dynamic>> updateQuantity(String cartItemId, int newQuantity) => updateCartItem(_normalizeId(cartItemId) ?? cartItemId, newQuantity);
  Future<Map<String, dynamic>> removeLineItem(String cartItemId) => removeCartItem(_normalizeId(cartItemId) ?? cartItemId);

  Future<Map<String, dynamic>> incrementItem(String productId) async {
    final String? resolvedProductId = _normalizeId(productId);
    if (resolvedProductId == null) return {"success": false, "message": "Invalid product ID"};
    
    final cartItemId = getCartItemId(resolvedProductId);
    if (cartItemId == null) return {"success": false, "message": "Item not in cart"};
    
    final currentQty = getItemQuantity(resolvedProductId);
    return updateQuantity(cartItemId, currentQty + 1);
  }

  Future<Map<String, dynamic>> decrementItem(String productId) async {
    final String? resolvedProductId = _normalizeId(productId);
    if (resolvedProductId == null) return {"success": false, "message": "Invalid product ID"};

    final cartItemId = getCartItemId(resolvedProductId);
    if (cartItemId == null) return {"success": false, "message": "Item not in cart"};

    final currentQty = getItemQuantity(resolvedProductId);
    if (currentQty > 1) {
      return updateQuantity(cartItemId, currentQty - 1);
    } else {
      return removeLineItem(cartItemId);
    }
  }

  Future<Map<String, dynamic>> addToCart({
    String? productId,
    String? restaurantId,
    String? restaurantName,
    int quantity = 1,
    double? looseQuantity,
    List<Map<String, dynamic>>? items,
    String? serviceType,
    List<dynamic>? paymentModes,
    String? businessType,
    String? pincode,
    String? country,
    Map<String, dynamic>? itemDetails,
  }) async {
    try {
      final List<Map<String, dynamic>> itemsToSend = (items != null) 
          ? List<Map<String, dynamic>>.from(items) 
          : [];
      
      if (itemsToSend.isEmpty && productId != null) {
        itemsToSend.add({
          ...?itemDetails,
          "itemId": productId,
          "name": itemDetails?['name'] ?? itemDetails?['productName'] ?? itemDetails?['title'] ?? "Product",
          "quantity": quantity,
          "loose": looseQuantity != null,
          "unit": itemDetails?['unit'],
          "unitValue": looseQuantity ?? itemDetails?['unitValue'] ?? 1,
          "totalPrice": itemDetails?['price'] ?? itemDetails?['totalPrice'] ?? 0,
          "photos": itemDetails?['photos'] ?? (itemDetails?['image'] != null ? [itemDetails?['image']] : []),
        });
      } else if (itemsToSend.isNotEmpty && itemDetails != null) {
        // If items were passed explicitly, still merge itemDetails into them to ensure metadata integrity
        for (var i = 0; i < itemsToSend.length; i++) {
          itemsToSend[i] = {
            "photos": itemDetails['photos'] ?? (itemDetails['image'] != null ? [itemDetails['image']] : []),
            ...itemDetails,
            ...itemsToSend[i],
          };
        }
      }

      // Final validation to ensure every item has valid metadata
      for (var it in itemsToSend) {
        // Prioritize itemDetails for name if explicit name is generic or missing
        if (it['name'] == null || it['name'].toString().trim().isEmpty || it['name'] == "Product") {
           it['name'] = itemDetails?['name'] ?? itemDetails?['productName'] ?? itemDetails?['title'] ?? it['name'] ?? "Product";
        }
        
        // Ensure photos are present
        if (it['photos'] == null || (it['photos'] as List).isEmpty) {
           it['photos'] = it['photos'] ?? itemDetails?['photos'] ?? (itemDetails?['image'] != null ? [itemDetails?['image']] : []);
        }

        // Final fallback for name
        if (it['name'] == null || it['name'].toString().trim().isEmpty) {
          it['name'] = "Product";
        }

        // Fix for sellUnit being an array (Pharmacy items)
        if (it['sellUnit'] is List) {
          final List units = it['sellUnit'];
          it['sellUnit'] = units.isNotEmpty ? units[0].toString() : "STRP";
        }

        // ✅ SANITIZE IDs to prevent [object Object] errors on backend
        final idFields = ['businessId', 'restaurantId', 'itemId', '_id'];
        for (var field in idFields) {
          if (it[field] != null && it[field] is Map) {
            final Map m = it[field];
            it[field] = m['_id']?.toString() ?? m['id']?.toString() ?? m['\$oid']?.toString() ?? it[field].toString();
          }
          // Final safety: if it's still a map or becomes "[object Object]" string, remove it or stringify properly
          if (it[field] is Map) it[field] = it[field].toString();
          if (it[field] == "[object Object]") it[field] = null;
        }
      }

      // Sanitize top-level restaurantId
      dynamic finalRestaurantId = restaurantId;
      if (finalRestaurantId is Map) {
        finalRestaurantId = finalRestaurantId['_id']?.toString() ?? finalRestaurantId['id']?.toString() ?? finalRestaurantId.toString();
      }
      if (finalRestaurantId == "[object Object]") finalRestaurantId = null;

      final body = {
        "restaurantId": finalRestaurantId,
        "restaurantName": restaurantName,
        "items": itemsToSend,
        if (serviceType != null) "serviceType": serviceType,
        if (paymentModes != null) "paymentModesAccepted": paymentModes,
        if (businessType != null) "businessType": businessType,
        if (pincode != null) "pinCode": pincode,
        if (country != null) "country": country,
      };

      final res = await Api.post('/api/cart', body);
      if (res != null) {
        // Backend returns the full updated carts list or the single cart
        if (res is List) {
          _carts = res;
        } else if (res['success'] == true) {
          await fetchCart();
        } else if (res['data'] != null) {
          final data = res['data'];
          _carts = data is List ? data : [data];
        } else {
          await fetchCart();
        }
        notifyListeners();
        return {"success": true, "message": "Added to cart"};
      }
      return {"success": false, "message": "Failed to add to cart"};
    } catch (e) {
      debugPrint("Add to cart error: $e");
      return {"success": false, "message": e.toString()};
    }
  }

  Future<Map<String, dynamic>> updateCartItem(String cartItemId, int newQuantity, {double? unitValue}) async {
    try {
      final cleanId = _normalizeId(cartItemId) ?? cartItemId;
      final body = {
        "quantity": newQuantity,
        if (unitValue != null) "unitValue": unitValue,
      };
      final res = await Api.put('/api/cart/item/$cleanId', body);
      if (res != null) {
        await fetchCart();
        return {"success": true};
      }
      return {"success": false, "message": "Failed to update quantity"};
    } catch (e) {
      return {"success": false, "message": e.toString()};
    }
  }

  Future<Map<String, dynamic>> removeCartItem(String cartItemId) async {
    try {
      final cleanId = _normalizeId(cartItemId) ?? cartItemId;
      final res = await Api.delete('/api/cart/item/$cleanId');
      if (res != null) {
        await fetchCart();
        return {"success": true};
      }
      return {"success": false, "message": "Failed to remove item"};
    } catch (e) {
      return {"success": false, "message": e.toString()};
    }
  }

  Future<void> clearCart() async {
    try {
      await Api.delete('/api/cart');
      _carts = [];
      notifyListeners();
    } catch (e) {
      debugPrint("Clear cart error: $e");
    }
  }
}
