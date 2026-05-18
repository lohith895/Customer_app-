import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../api/api.dart';
import '../../context/cart_context.dart';
import '../../context/wishlist_context.dart';
import '../../utils/image_utils.dart';
import '../../utils/nav_utils.dart';

// API Configuration
String apiUrl = Api.baseUrl;

// ── Helpers ───────────────────────────────────────────────────────────────
const Map<String, Map<String, dynamic>> sectionConfig = {
  "grocery": {
    "title": "Grocery",
    "path": "/products/category?category=grocery",
    "accentColor": Colors.green,
    "softBg": Color(0xFFECFDF5),
    "bannerImage": "uploads/grocerybanner.jpeg",
    "bannerEyebrow": "Fresh & Healthy",
    "bannerTitleLine1": "Grocery",
    "bannerTitleLine2": "Essentials",
    "emptyState": "No grocery products found",
  },
  "pharmacy": {
    "title": "Medicine",
    "path": "/products/category?category=pharmacy",
    "accentColor": Colors.teal,
    "softBg": Color(0xFFF0FDF4),
    "bannerImage": "uploads/medicinebanner.jpeg",
    "bannerEyebrow": "Daily care",
    "bannerTitleLine1": "Medicine",
    "bannerTitleLine2": "Essentials",
    "emptyState": "No medicine products found",
  },
  "restaurant": {
    "title": "Food",
    "path": "/products/category?category=restaurant",
    "accentColor": Colors.orange,
    "softBg": Color(0xFFFFF7ED),
    "bannerImage": "uploads/foodbanner.jpg",
    "bannerEyebrow": "Fresh & tasty",
    "bannerTitleLine1": "Food",
    "bannerTitleLine2": "Favorites",
    "emptyState": "No food items found",
  },
};

String getQuantityLabel(dynamic value, String? unit) {
  final valNum = double.tryParse(value.toString()) ?? 0.0;
  final u = (unit ?? "").toLowerCase();
  if (u == "ltr" || u == "liter" || u == "l" || u == "ml") {
    return valNum >= 1000 ? "${(valNum / 1000).toStringAsFixed(1)} L" : "${valNum.toInt()} ml";
  }
  return valNum >= 1000 ? "${(valNum / 1000).toStringAsFixed(1)} kg" : "${valNum.toInt()} g";
}

String getUnitDisplay(String? unit) {
  final u = (unit ?? "").toLowerCase();
  if (u == "ltr" || u == "liter" || u == "l") return "/ liter";
  if (u == "kg" || u == "g" || u == "gram") return "/ kg";
  return "";
}

double calculateLoosePrice(double basePrice, double quantity) {
  return double.parse(((basePrice * quantity) / 1000).toStringAsFixed(2));
}

bool isUSCountry(String? value) {
  final n = (value ?? "").trim().toLowerCase();
  if (n.isEmpty) return false;
  final matches = ["us", "usa", "u.s.", "u.s.a", "america", "american", "united states", "united states of america"];
  return matches.contains(n);
}

String resolveCurrency(Map<String, dynamic> item) {
  return "₹"; // Hardcoded INR resolution for logic mimicry, replace dynamically if needed
}

bool? isStoreOpenByTime(Map<String, dynamic>? operatingHours) {
  if (operatingHours == null) return null;
  final openTimeStr = operatingHours["openTime"];
  final closeTimeStr = operatingHours["closeTime"];
  if (openTimeStr == null || closeTimeStr == null) return null;
  
  final now = DateTime.now();
  final currentTime = now.hour * 60 + now.minute;
  
  try {
    final openParts = openTimeStr.toString().split(":");
    final closeParts = closeTimeStr.toString().split(":");
    final openTimeMinutes = int.parse(openParts[0]) * 60 + int.parse(openParts[1]);
    final closeTimeMinutes = int.parse(closeParts[0]) * 60 + int.parse(closeParts[1]);
    
    if (closeTimeMinutes > openTimeMinutes) {
      return currentTime >= openTimeMinutes && currentTime < closeTimeMinutes;
    }
    return currentTime >= openTimeMinutes || currentTime < closeTimeMinutes;
  } catch (e) {
    return null;
  }
}

String normalizeCategoryValue(String? value) {
  return (value ?? "").toLowerCase().trim().replaceAll(RegExp(r'[^a-z0-9]+'), '-').replaceAll(RegExp(r'-+'), '-');
}

// ── Module-level caches ───────────────────────────────────────────────────
final Map<String, Map<String, dynamic>> showcaseCatCache = {};
final Map<String, Map<String, dynamic>> showcaseProdCache = {};
const int showcaseCacheTtl = 5 * 60 * 1000;

Map<String, dynamic>? getCatCached(String bType) {
  final e = showcaseCatCache[bType];
  if (e == null || DateTime.now().millisecondsSinceEpoch - e['ts'] > showcaseCacheTtl) return null;
  return e['data'];
}

void setCatCached(String bType, Map<String, dynamic> data) {
  showcaseCatCache[bType] = {'data': data, 'ts': DateTime.now().millisecondsSinceEpoch};
}

List<dynamic>? getProdCached(String bType, String? cat) {
  final key = "${bType}__${cat ?? "__all"}";
  final e = showcaseProdCache[key];
  if (e == null || DateTime.now().millisecondsSinceEpoch - e['ts'] > showcaseCacheTtl) return null;
  return e['data'];
}

void setProdCached(String bType, String? cat, List<dynamic> data) {
  final key = "${bType}__${cat ?? "__all"}";
  showcaseProdCache[key] = {'data': data, 'ts': DateTime.now().millisecondsSinceEpoch};
}

// ── Category Images Mapping ───────────────────────────────────────────────
const Map<String, Map<String, String>> categoryImagesByType = {
  "grocery": {
    "fruits": "uploads/fruits.webp",
    "vegetables": "uploads/veg.webp",
    "vegetable": "uploads/veg.webp",
    "dairy": "uploads/category-grocery.jpeg",
    "bakery": "uploads/category-grocery.jpeg",
    "beverages": "uploads/category-grocery.jpeg",
    "beverage": "uploads/category-grocery.jpeg",
    "snacks": "uploads/category-grocery.jpeg",
    "snack": "uploads/category-grocery.jpeg",
    "meat": "uploads/category-grocery.jpeg",
    "spices": "uploads/masala-spices.jpg",
    "spice": "uploads/masala-spices.jpg",
    "oils": "uploads/category-grocery.jpeg",
    "oil": "uploads/category-grocery.jpeg",
    "cereals": "uploads/category-grocery.jpeg",
    "cereal": "uploads/category-grocery.jpeg",
    "cleaning": "uploads/category-grocery.jpeg",
    "personal": "uploads/category-grocery.jpeg",
    "atta": "uploads/atta-flours-sooji.png",
    "breakfast": "uploads/category-grocery.jpeg",
    "dals": "uploads/dals.jpg",
    "rice": "uploads/rice.jpg",
  },
  "pharmacy": {
    "vitamins": "uploads/vitamins.jpg",
    "supplement": "uploads/supplements.jpg",
    "supplements": "uploads/supplements.jpg",
    "skin": "uploads/category-pharmacy.jpg",
    "hair": "uploads/category-pharmacy.jpg",
    "baby": "uploads/category-pharmacy.jpg",
    "mother": "uploads/category-pharmacy.jpg",
    "elderly": "uploads/category-pharmacy.jpg",
    "ayurvedic": "uploads/ayurvedic.jpg",
    "personal": "uploads/personal-care.jpeg",
    "sexual": "uploads/category-pharmacy.jpg",
    "nutrition": "uploads/category-pharmacy.jpg",
    "wellness": "uploads/category-pharmacy.jpg",
    "tablet": "uploads/category-pharmacy.jpg",
    "syrup": "uploads/category-pharmacy.jpg",
    "medicine": "uploads/category-pharmacy.jpg",
    "care": "uploads/category-pharmacy.jpg",
  },
  "restaurant": {
    "biryani": "uploads/category-restaurant.jpeg",
    "biryanis": "uploads/category-restaurant.jpeg",
    "combo": "uploads/category-restaurant.jpeg",
    "combos": "uploads/category-restaurant.jpeg",
    "fast": "uploads/category-restaurant.jpeg",
    "south": "uploads/category-restaurant.jpeg",
    "south-indian": "uploads/category-restaurant.jpeg",
    "beverage": "uploads/category-restaurant.jpeg",
    "beverages": "uploads/category-restaurant.jpeg",
    "chinese": "uploads/category-restaurant.jpeg",
    "dessert": "uploads/category-restaurant.jpeg",
    "desserts": "uploads/category-restaurant.jpeg",
    "north": "uploads/category-restaurant.jpeg",
    "north-indian": "uploads/category-restaurant.jpeg",
    "street": "uploads/category-restaurant.jpeg",
    "street-food": "uploads/category-restaurant.jpeg",
    "pizza": "uploads/category-restaurant.jpeg",
    "burger": "uploads/category-restaurant.jpeg",
    "food": "uploads/category-restaurant.jpeg",
    "idly": "uploads/category-restaurant.jpeg",
  },
};

String? getCategoryImage(String categoryName, String businessType) {
  final key = categoryName.toLowerCase().trim();
  final imageMap = categoryImagesByType[businessType] ?? categoryImagesByType["grocery"]!;
  
  for (var entry in imageMap.entries) {
    if (key.contains(entry.key) || entry.key.contains(key)) return entry.value;
  }
  return null;
}

// ── Modals ────────────────────────────────────────────────────────────────
void showLooseItemModal(BuildContext context, Map<String, dynamic> item, Function(double) onConfirm) {
  final basePrice = double.tryParse((item['salePrice'] ?? item['totalPrice'] ?? item['price'] ?? "0").toString()) ?? 0.0;
  final options = [100.0, 250.0, 500.0, 750.0, 1000.0];
  double selected = options[0];

  showDialog(
    context: context,
    builder: (context) => StatefulBuilder(builder: (context, setState) {
      final calcPrice = calculateLoosePrice(basePrice, selected);
      return Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Select Quantity", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              ...options.map((opt) => RadioListTile<double>(
                title: Text(getQuantityLabel(opt, item['unit'])),
                subtitle: Text("₹${calculateLoosePrice(basePrice, opt)}"),
                value: opt,
                // ignore: deprecated_member_use
                groupValue: selected,
                // ignore: deprecated_member_use
                onChanged: (val) {
                  if (val != null) setState(() => selected = val);
                },
              )),
              const Divider(),
              Text("Total Price: ₹$calcPrice", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      onConfirm(selected);
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                    child: const Text("Add to Cart"),
                  )
                ],
              )
            ],
          ),
        ),
      );
    })
  );
}

// ── Conflict Modals ───────────────────────────────────────────────────────
void showCartConflictDialog(BuildContext context, {required String existingStore, required String newStore, required VoidCallback onConfirm}) {
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text("Replace Cart Items?", style: TextStyle(fontWeight: FontWeight.bold)),
      content: Text('Your cart has items from "$existingStore". Replace with items from "$newStore"?\nYou can only order from one store at a time.', style: const TextStyle(fontSize: 14)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel", style: TextStyle(color: Colors.grey))),
        ElevatedButton(
          onPressed: () { Navigator.pop(context); onConfirm(); },
          style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
          child: const Text("Reset"),
        )
      ],
    )
  );
}

void showStoreClosedDialog(BuildContext context, {required String storeName, required VoidCallback onConfirm}) {
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text("Store Currently Closed", style: TextStyle(fontWeight: FontWeight.bold)),
      content: Text('"$storeName" is currently closed. Your order will be processed when the store opens.\nYou can still add items to cart.', style: const TextStyle(fontSize: 14)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel", style: TextStyle(color: Colors.grey))),
        ElevatedButton(
          onPressed: () { Navigator.pop(context); onConfirm(); },
          style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
          child: const Text("Add to Cart"),
        )
      ],
    )
  );
}

// ── Mobile Product Card ───────────────────────────────────────────────────
class GroceryMobileProductCard extends StatefulWidget {
  final Map<String, dynamic> item;
  final Function(Map<String, dynamic>, double?) onAddToCart;
  final Function(Map<String, dynamic>) onIncrement;
  final Function(Map<String, dynamic>) onDecrement;
  final bool Function(String) checkIsInCart;
  final int Function(String) getItemQuantity;
  final bool Function(String) isUpdating;
  final String businessType;
  final bool Function(String) checkIsInWishlist;
  final Function(Map<String, dynamic>) onToggleWishlist;

  const GroceryMobileProductCard({
    super.key, 
    required this.item, 
    required this.onAddToCart,
    required this.onIncrement,
    required this.onDecrement,
    required this.checkIsInCart,
    required this.getItemQuantity,
    required this.isUpdating,
    required this.businessType,
    required this.checkIsInWishlist,
    required this.onToggleWishlist,
  });

  @override
  State<GroceryMobileProductCard> createState() => _GroceryMobileProductCardState();
}

class _GroceryMobileProductCardState extends State<GroceryMobileProductCard> {
  bool isAdding = false;

  void triggerAdd(double? qty) async {
    setState(() => isAdding = true);
    await widget.onAddToCart(widget.item, qty);
    setState(() => isAdding = false);
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final String itemId = item['_id'] ?? '';
    final currentPrice = item['salePrice'] ?? item['totalPrice'] ?? item['price'] ?? 0;
    final originalPrice = item['totalPrice'];
    final imageUrl = ImageUtils.extractImageUrl(item);
    final isOutOfStock = item['stock'] == 0 || item['inStock'] == false;
    final isLoose = item['loose'] == true;

    bool inCart = widget.checkIsInCart(itemId);
    int quantity = widget.getItemQuantity(itemId);
    bool updating = widget.isUpdating(itemId);
    bool isRestaurant = widget.businessType.toLowerCase().contains('restaurant') || widget.businessType.toLowerCase().contains('food');

    return GestureDetector(
      onTap: () {
        debugPrint("Tapped on Grocery Showcase product ID: $itemId");
        NavUtils.pushNamedDebounced(context, '/product/$itemId', arguments: {'productId': itemId});
      },
      child: Container(
        width: 115,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
        ),
        clipBehavior: Clip.hardEdge,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 100,
              width: 115,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (imageUrl != null)
                    ImageUtils.buildImage(imageUrl, fit: BoxFit.cover, errorWidget: Container(color: Colors.grey.shade200))
                  else
                    Container(color: Colors.grey.shade200),
                  
                  // Wishlist Icon
                  Positioned(
                    top: 6, right: 6,
                    child: GestureDetector(
                      onTap: () => widget.onToggleWishlist(item),
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.9), shape: BoxShape.circle),
                        child: Icon(
                          widget.checkIsInWishlist(itemId) ? Icons.favorite : Icons.favorite_border,
                          color: widget.checkIsInWishlist(itemId) ? Colors.red : Colors.grey,
                          size: 13,
                        ),
                      ),
                    ),
                  ),
                  
                  if (isOutOfStock)
                    Container(color: Colors.white60, child: const Center(child: Text("Out of Stock", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold)))),

                  Positioned(
                    bottom: 4, right: 4,
                    child: (!isOutOfStock && !(inCart && quantity > 0 && !isRestaurant))
                      ? GestureDetector(
                          onTap: () {
                            if (isLoose && !inCart) {
                              showLooseItemModal(context, item, (q) => triggerAdd(q));
                            } else if (inCart) {
                              widget.onIncrement(item);
                            } else {
                              triggerAdd(null);
                            }
                          },
                          child: Container(
                            height: 32, width: 32,
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.blue.shade600, width: 2)),
                            child: isAdding ? const Padding(padding: EdgeInsets.all(6.0), child: CircularProgressIndicator(strokeWidth: 2)) : Icon(Icons.add, color: Colors.blue.shade600, size: 16),
                          ),
                        )
                      : (!isOutOfStock && inCart && quantity > 0 && !isRestaurant)
                        ? Container(
                            height: 32,
                            decoration: BoxDecoration(color: Colors.blue.shade600, borderRadius: BorderRadius.circular(8)),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                GestureDetector(
                                  onTap: () { if (!updating) widget.onDecrement(item); },
                                  child: Container(width: 28, alignment: Alignment.center, child: updating ? const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : Icon(quantity == 1 ? Icons.delete_outline : Icons.remove, color: Colors.white, size: 14)),
                                ),
                                Text("$quantity", style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                                GestureDetector(
                                  onTap: () { if (!updating) widget.onIncrement(item); },
                                  child: Container(width: 28, alignment: Alignment.center, child: updating ? const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.add, color: Colors.white, size: 14)),
                                ),
                              ],
                            ),
                          )
                        : const SizedBox.shrink()
                  )
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item['name'] ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                  Text(item['businessName'] ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 9, color: Colors.grey.shade500)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text("₹$currentPrice", style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.black87)),
                      if (originalPrice != null && originalPrice.toString() != currentPrice.toString())
                        Padding(
                          padding: const EdgeInsets.only(left: 4),
                          child: Text("₹$originalPrice", style: const TextStyle(fontSize: 10, color: Colors.grey, decoration: TextDecoration.lineThrough)),
                        ),
                      if (isLoose)
                        Text(getUnitDisplay(item['unit']), style: const TextStyle(fontSize: 9, color: Colors.grey)),
                    ],
                  )
                ],
              ),
            )
          ],
        ),
      ),
    );
  }
}

// ── Main Component ────────────────────────────────────────────────────────
class GroceryShowcaseMobile extends StatefulWidget {
  final String businessType;
  const GroceryShowcaseMobile({super.key, this.businessType = "grocery"});

  @override
  State<GroceryShowcaseMobile> createState() => _GroceryShowcaseMobileState();
}

class _GroceryShowcaseMobileState extends State<GroceryShowcaseMobile> {
  List<dynamic> categories = [];
  List<dynamic> allCategories = [];
  List<String> availableCategories = [];
  String? activeCategory;
  List<dynamic> items = [];
  
  bool loading = true;
  bool catLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchCategories();
    _fetchProducts();
  }

  Future<void> _fetchCategories() async {
    final cached = getCatCached(widget.businessType);
    if (cached != null) {
      if (mounted) {
        setState(() {
        categories = cached['parents'];
        allCategories = cached['all'];
        catLoading = false;
      });
      }
      return;
    }

    try {
      final res = await Api.get('/api/categories?businessType=${widget.businessType}');
      // Api.get already does jsonDecode and returns the data payload from our backend.
      // Assuming response structure is { success: true, data: [...] }
      final dataList = res is Map ? res['data'] : res;
      if (dataList != null && dataList is List) {
        final parents = dataList.where((c) => c['parentKey'] == null).toList();
        setCatCached(widget.businessType, {'parents': parents, 'all': dataList});
        if (mounted) {
          setState(() {
          categories = parents;
          allCategories = dataList;
          catLoading = false;
        });
        }
      }
    } catch (e) {
      if (mounted) setState(() => catLoading = false);
    }
  }

  Future<void> _fetchProducts() async {
    if (mounted) setState(() => loading = true);
    
    final cached = getProdCached(widget.businessType, activeCategory);
    if (cached != null) {
      if (mounted) setState(() { items = cached; loading = false; });
      return;
    }

    try {
      final url = activeCategory != null 
          ? '/api/menu/public/by-business-type?type=${widget.businessType}&category=$activeCategory&limit=100&page=1'
          : '/api/menu/public/by-business-type?type=${widget.businessType}&limit=100&page=1';
      
      debugPrint("🛒 Fetching Grocery items: $url");
      final res = await Api.get(url);
      
      if (res != null) {
        debugPrint("✅ Grocery Response received");
        // data could be inside res['data'] or res itself
        final data = (res is Map && res['data'] != null) ? res['data'] : res;
        
        List<dynamic> fetchedItems = [];
        if (data is List) {
          fetchedItems = data.whereType<Map>().toList();
        } else if (data is Map && data['items'] is List) {
          fetchedItems = (data['items'] as List).whereType<Map>().toList();
        } else if (res is Map && res['items'] is List) {
          fetchedItems = (res['items'] as List).whereType<Map>().toList();
        }
        
        debugPrint("📦 Parsed ${fetchedItems.length} grocery items for ${widget.businessType}");
            
        if (data is Map && data['categories'] != null) {
          availableCategories = (data['categories'] as List).map((c) => c['category'].toString()).toList();
        }
        
        setProdCached(widget.businessType, activeCategory, fetchedItems);
        if (mounted) {
          setState(() {
            items = fetchedItems;
            loading = false;
          });
        }
      } else {
        debugPrint("⚠️ Grocery Response was null");
        if (mounted) setState(() => loading = false);
      }
    } catch (e, stack) {
      debugPrint("❌ Grocery Error: $e");
      debugPrint(stack.toString());
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void didUpdateWidget(covariant GroceryShowcaseMobile oldWidget) {
    if (oldWidget.businessType != widget.businessType) {
      _fetchCategories();
      _fetchProducts();
    }
    super.didUpdateWidget(oldWidget);
  }

  // Cart state managed by Provider


  bool checkIsInCart(String id) {
    return context.read<CartContext>().isInCart(id);
  }

  int getItemQuantity(String id) {
    return context.read<CartContext>().getItemQuantity(id);
  }

  bool checkIsInWishlist(String id) {
    return context.read<WishlistContext>().isInWishlist(id);
  }

  void handleToggleWishlist(Map<String, dynamic> item) {
    context.read<WishlistContext>().toggleWishlist(item['_id'] ?? item['id']);
  }

  Future<void> handleAddToCart(Map<String, dynamic> item, double? looseQuantity) async {
    final businessId = item['businessId'] ?? item['restaurantId'] ?? item['supplierId'];
    final businessName = item['businessName'] ?? item['restaurantName'] ?? item['supplierName'] ?? "Store";
    final cartCtx = context.read<CartContext>();
    
    // Check conflict
    if (cartCtx.restaurantId != null && cartCtx.restaurantId != businessId) {
      showCartConflictDialog(context, existingStore: cartCtx.restaurantName ?? 'Another Store', newStore: businessName, onConfirm: () async {
        await cartCtx.clearCart();
        await cartCtx.addToCart(
          productId: item['_id'],
          restaurantId: businessId,
          restaurantName: businessName,
          looseQuantity: looseQuantity,
          itemDetails: item,
        );
      });
      return;
    }

    // Check store open
    bool isOpen = isStoreOpenByTime(item['operatingHours']) ?? true;
    if (!isOpen) {
      showStoreClosedDialog(context, storeName: businessName, onConfirm: () async {
        await cartCtx.addToCart(
          productId: item['_id'],
          restaurantId: businessId,
          restaurantName: businessName,
          looseQuantity: looseQuantity,
          itemDetails: item,
        );
      });
      return;
    }

    // Direct Add
    await cartCtx.addToCart(
      productId: item['_id'],
      restaurantId: businessId,
      restaurantName: businessName,
      looseQuantity: looseQuantity,
      itemDetails: item,
    );
  }

  void handleIncrement(Map<String, dynamic> item) {
    final cartCtx = context.read<CartContext>();
    final String itemId = (item['_id'] ?? item['id'] ?? '').toString();
    cartCtx.incrementItem(itemId);
  }

  void handleDecrement(Map<String, dynamic> item) {
    final cartCtx = context.read<CartContext>();
    final String itemId = (item['_id'] ?? item['id'] ?? '').toString();
    cartCtx.decrementItem(itemId);
  }

  final ScrollController _scrollController = ScrollController();

  void handleHorizontalScroll(bool left) {
    if (_scrollController.hasClients) {
      final offset = _scrollController.offset + (left ? -300 : 300);
      _scrollController.animateTo(
        offset.clamp(0.0, _scrollController.position.maxScrollExtent),
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Watch contexts
    context.watch<CartContext>();
    context.watch<WishlistContext>();
    final config = sectionConfig[widget.businessType] ?? sectionConfig['grocery']!;
    
    if (!catLoading && categories.isEmpty && !loading && items.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GestureDetector(
                onTap: () => NavUtils.pushNamedDebounced(context, '/categories', arguments: {'preSelect': widget.businessType}),
                child: Text(config['title'], style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: config['accentColor'])),
              ),
              Row(
                children: [
                  GestureDetector(
                    onTap: () => handleHorizontalScroll(true),
                    child: Container(decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300), shape: BoxShape.circle), child: const Icon(Icons.chevron_left, size: 20)),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => handleHorizontalScroll(false),
                    child: Container(decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300), shape: BoxShape.circle), child: const Icon(Icons.chevron_right, size: 20)),
                  ),
                ],
              )
            ],
          ),
        ),

        // Category Circles
        if (!catLoading && categories.isNotEmpty)
          SizedBox(
            height: 90,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: categories.length + 1,
              itemBuilder: (context, index) {
                if (index == 0) {
                  final isActive = activeCategory == null;
                  return GestureDetector(
                    onTap: () {
                      setState(() => activeCategory = null);
                      _fetchProducts();
                    },
                    child: Container(
                      width: 56,
                      margin: const EdgeInsets.only(right: 12),
                      child: Column(
                        children: [
                          Container(
                            height: 48,
                            width: 48,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isActive ? config['accentColor'] : Colors.grey.shade100,
                              border: Border.all(color: isActive ? config['accentColor'] : Colors.grey.shade300, width: 2),
                            ),
                            child: Center(child: Text("All", style: TextStyle(color: isActive ? Colors.white : Colors.black54, fontSize: 12, fontWeight: FontWeight.bold))),
                          ),
                          const SizedBox(height: 4),
                          Text("All", style: TextStyle(fontSize: 9, color: isActive ? config['accentColor'] : Colors.grey.shade600, fontWeight: FontWeight.bold))
                        ],
                      ),
                    ),
                  );
                }

                final cat = categories[index - 1];
                final catName = cat['name'] ?? cat['key'] ?? '';
                final catKey = cat['key'] ?? cat['name'];
                final isActive = activeCategory == catKey;
                final img = getCategoryImage(catName, widget.businessType);

                return GestureDetector(
                  onTap: () {
                    setState(() => activeCategory = isActive ? null : catKey);
                    _fetchProducts();
                  },
                  child: Container(
                    width: 56,
                    margin: const EdgeInsets.only(right: 12),
                    child: Column(
                      children: [
                        Container(
                          height: 48,
                          width: 48,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: isActive ? config['accentColor'] : Colors.grey.shade300, width: 2),
                          ),
                          clipBehavior: Clip.hardEdge,
                          child: ImageUtils.buildImage(img, fit: BoxFit.cover, errorWidget: Container(color: Colors.grey.shade200)),
                        ),
                        const SizedBox(height: 4),
                        Text(catName, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 9, color: isActive ? config['accentColor'] : Colors.grey.shade600, fontWeight: FontWeight.bold))
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

        // Products Grid Array
        if (!loading && items.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(left: 16.0, top: 8.0, bottom: 16.0),
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  height: 400, // Increased from 350 to prevent overflow
                  child: ListView.builder(
                    controller: _scrollController,
                    scrollDirection: Axis.horizontal,
                    itemCount: 1 + (items.length > 2 ? ((items.length - 2) / 2).ceil() : 0),
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        // Col 1: Banner top, 2 products bottom
                        return Padding(
                          padding: const EdgeInsets.only(right: 12.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Banner
                              Container(
                                width: 240,
                                height: 140,
                                decoration: BoxDecoration(borderRadius: BorderRadius.circular(16)),
                                clipBehavior: Clip.hardEdge,
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    ImageUtils.buildImage(config['bannerImage'], fit: BoxFit.cover, errorWidget: Container(color: config['accentColor'])),
                                    Container(color: Colors.black45),
                                    Padding(
                                      padding: const EdgeInsets.all(12.0),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisAlignment: MainAxisAlignment.end,
                                        children: [
                                          Text(config['bannerEyebrow'], style: const TextStyle(color: Colors.white, fontSize: 10)),
                                          Text("${config['bannerTitleLine1']}\n${config['bannerTitleLine2']}", style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold, height: 1.1)),
                                        ],
                                      ),
                                    )
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              
                              // Bottom 2 products of first block
                              Row(
                                children: [
                                  if (items.isNotEmpty) 
                                    GroceryMobileProductCard(
                                      item: items[0], onAddToCart: handleAddToCart, businessType: widget.businessType,
                                      onIncrement: handleIncrement, onDecrement: handleDecrement, 
                                      checkIsInCart: checkIsInCart, getItemQuantity: getItemQuantity, 
                                      isUpdating: (id) => false,
                                      checkIsInWishlist: checkIsInWishlist,
                                      onToggleWishlist: handleToggleWishlist,
                                    ),
                                  const SizedBox(width: 10),
                                  if (items.length > 1) 
                                    GroceryMobileProductCard(
                                      item: items[1], onAddToCart: handleAddToCart, businessType: widget.businessType,
                                      onIncrement: handleIncrement, onDecrement: handleDecrement, 
                                      checkIsInCart: checkIsInCart, getItemQuantity: getItemQuantity, 
                                      isUpdating: (id) => false,
                                      checkIsInWishlist: checkIsInWishlist,
                                      onToggleWishlist: handleToggleWishlist,
                                    ),
                                  if (items.length <= 1) const SizedBox(width: 115)
                                ],
                              )
                            ],
                          ),
                        );
                      }

                      // Blocks of 2 products stacked
                      final productIndex = 2 + (index - 1) * 2;
                      return Padding(
                        padding: const EdgeInsets.only(right: 12.0),
                        child: Column(
                          children: [
                            GroceryMobileProductCard(
                              item: items[productIndex], onAddToCart: handleAddToCart, businessType: widget.businessType,
                              onIncrement: handleIncrement, onDecrement: handleDecrement, 
                              checkIsInCart: checkIsInCart, getItemQuantity: getItemQuantity, 
                              isUpdating: (id) => false,
                              checkIsInWishlist: checkIsInWishlist,
                              onToggleWishlist: handleToggleWishlist,
                            ),
                            const SizedBox(height: 12),
                            if (productIndex + 1 < items.length)
                              GroceryMobileProductCard(
                                item: items[productIndex + 1], onAddToCart: handleAddToCart, businessType: widget.businessType,
                                onIncrement: handleIncrement, onDecrement: handleDecrement, 
                                checkIsInCart: checkIsInCart, getItemQuantity: getItemQuantity, 
                                isUpdating: (id) => false,
                                checkIsInWishlist: checkIsInWishlist,
                                onToggleWishlist: handleToggleWishlist,
                              )
                            else
                              const SizedBox(height: 148, width: 115) // Adjusted height
                          ],
                        ),
                      );
                    },
                  ),
                ),
                
                // Overlay Arrows
                Positioned(
                  left: 0,
                  child: _buildArrow(true),
                ),
                Positioned(
                  right: 16, // since padding-left is 16
                  child: _buildArrow(false),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: GestureDetector(
              onTap: () {
                final categoryPath = config['path'] ?? '/products/category?category=${widget.businessType}';
                Navigator.pushNamed(context, categoryPath);
              },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text("View All ${config['title']} Products", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: config['accentColor'])),
                  const SizedBox(width: 4),
                  Icon(Icons.chevron_right, size: 16, color: config['accentColor']),
                ],
              ),
            ),
          ),
        ],
      );
  }

  Widget _buildArrow(bool left) {
    return GestureDetector(
      onTap: () => handleHorizontalScroll(left),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.9),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Icon(
          left ? Icons.chevron_left : Icons.chevron_right,
          size: 20,
          color: Colors.black87,
        ),
      ),
    );
  }

}
