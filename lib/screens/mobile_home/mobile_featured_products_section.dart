import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fluttertoast/fluttertoast.dart';
import '../../api/api.dart';
import '../../context/cart_context.dart';
import '../../context/wishlist_context.dart';
import '../../utils/image_utils.dart';
import '../../utils/nav_utils.dart';
import '../mobile_collection_products_page.dart';

// API Configuration
String apiUrl = Api.baseUrl;

const List<Map<String, String?>> categories = [
  {"label": "All", "value": null},
  {"label": "Food", "value": "restaurant"},
  {"label": "Grocery", "value": "grocery"},
  {"label": "Medicines", "value": "pharmacy"},
];

const Map<String, dynamic> sampleImages = {
  "restaurant": {"default": "uploads/category-restaurant.jpeg"},
  "grocery": {"default": "uploads/category-grocery.jpeg"},
  "pharmacy": {"default": "uploads/category-pharmacy.jpg"},
  "cloth": {"default": "uploads/category-clothing.jpeg"},
  "generic": [
    "uploads/generic_image.png",
    "uploads/generic_image.jpeg",
  ],
};

// ── Cache ─────────────────────────────────────────────────────────────
const int cacheTtlMs = 300000;
final Map<String, Map<String, dynamic>> featuredProductsCache = {};

List<dynamic>? getFeaturedCached(String? category) {
  final key = category ?? "all";
  final e = featuredProductsCache[key];
  if (e == null || DateTime.now().millisecondsSinceEpoch - e['ts'] > cacheTtlMs) return null;
  return e['data'];
}

void setFeaturedCached(String? category, List<dynamic> data) {
  final key = category ?? "all";
  featuredProductsCache[key] = {'data': data, 'ts': DateTime.now().millisecondsSinceEpoch};
}

// ── Helpers ───────────────────────────────────────────────────────────────
String getSampleImage(String? businessType, String? productId) {
  final type = (businessType ?? "").toLowerCase();
  if (sampleImages[type] is Map && sampleImages[type]?["default"] != null) {
    return sampleImages[type]!["default"];
  }
  
  final genericRaw = sampleImages["generic"];
  if (genericRaw is List && genericRaw.isNotEmpty) {
    if (productId != null && productId.isNotEmpty) {
      int sum = 0;
      for (int i = 0; i < productId.length; i++) {
         sum += productId.codeUnitAt(i);
      }
      return genericRaw[sum % genericRaw.length].toString();
    }
    return genericRaw[0].toString();
  }
  return "uploads/generic_image.png";
}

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
              Row(
                children: const [
                  Icon(Icons.scale, color: Colors.orange),
                  SizedBox(width: 8),
                  Text("Select Quantity", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 16),
              ...options.map((opt) => RadioListTile<double>(
                activeColor: Colors.orange,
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
              Text("Total Price: ₹$calcPrice", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.orange)),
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
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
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
class FeaturedMobileProductCard extends StatefulWidget {
  final Map<String, dynamic> item;
  final Function(Map<String, dynamic>, double?) onAddToCart;
  final Function(Map<String, dynamic>) onIncrement;
  final Function(Map<String, dynamic>) onDecrement;
  final bool Function(String) checkIsInCart;
  final int Function(String) getItemQuantity;
  final bool Function(String) isUpdating;
  final bool Function(String) checkIsInWishlist;
  final Function(Map<String, dynamic>) onToggleWishlist;

  const FeaturedMobileProductCard({
    super.key, 
    required this.item, 
    required this.onAddToCart,
    required this.onIncrement,
    required this.onDecrement,
    required this.checkIsInCart,
    required this.getItemQuantity,
    required this.isUpdating,
    required this.checkIsInWishlist,
    required this.onToggleWishlist,
  });

  @override
  State<FeaturedMobileProductCard> createState() => _FeaturedMobileProductCardState();
}

class _FeaturedMobileProductCardState extends State<FeaturedMobileProductCard> {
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
    final businessType = item['businessType'] ?? item['type'] ?? '';
    final imageUrl = ImageUtils.extractImageUrl(item);
    final isOutOfStock = item['stock'] == 0 || item['inStock'] == false;
    final isLoose = item['loose'] == true;
    final storeName = item['businessName'] ?? item['restaurantName'] ?? item['supplierName'] ?? "Store";

    bool inCart = widget.checkIsInCart(itemId);
    int quantity = widget.getItemQuantity(itemId);
    bool updating = widget.isUpdating(itemId);
    bool isRestaurant = businessType.toLowerCase().contains('restaurant') || businessType.toLowerCase().contains('food');

    return GestureDetector(
      onTap: () {
        debugPrint("Tapped on Featured product ID: $itemId");
        NavUtils.pushNamedDebounced(context, '/product/$itemId', arguments: {'productId': itemId});
      },
      child: Container(
        width: 115,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE8ECF2)),
          boxShadow: const [BoxShadow(color: Color.fromRGBO(15,23,42,0.06), blurRadius: 24, offset: Offset(0, 8))]
        ),
        clipBehavior: Clip.hardEdge,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 108,
              width: 115,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ImageUtils.buildImage(imageUrl, fit: BoxFit.cover, errorWidget: Container(color: Colors.grey.shade200)),
                  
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
                          size: 14,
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
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xFF1976F3), width: 2)),
                            child: isAdding ? const Padding(padding: EdgeInsets.all(6.0), child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.add, color: Color(0xFF1976F3), size: 16),
                          ),
                        )
                      : (!isOutOfStock && inCart && quantity > 0 && !isRestaurant)
                        ? Container(
                            height: 32,
                            decoration: BoxDecoration(color: const Color(0xFF1976F3), borderRadius: BorderRadius.circular(8)),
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
                  Text(item['name'] ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF2E3432))),
                  Text(storeName, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 9, color: Colors.grey.shade400)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text("₹$currentPrice", style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF1F2937))),
                      if (originalPrice != null && originalPrice.toString() != currentPrice.toString())
                        Padding(
                          padding: const EdgeInsets.only(left: 4),
                          child: Text("₹$originalPrice", style: const TextStyle(fontSize: 10, color: Colors.grey, decoration: TextDecoration.lineThrough)),
                        ),
                      if (isLoose)
                        Text(getUnitDisplay(item['unit']), style: const TextStyle(fontSize: 10, color: Colors.grey)),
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
class MobileFeaturedProductsSection extends StatefulWidget {
  const MobileFeaturedProductsSection({super.key});

  @override
  State<MobileFeaturedProductsSection> createState() => _MobileFeaturedProductsSectionState();
}

class _MobileFeaturedProductsSectionState extends State<MobileFeaturedProductsSection> {
  List<dynamic> items = [];
  String? activeCategory;
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    _fetchItems();
  }

  Future<void> _fetchItems({String? category}) async {
    if (mounted) setState(() { loading = true; error = null; });
    
    final catToFetch = category ?? activeCategory;
    final cached = getFeaturedCached(catToFetch);
    if (cached != null) {
      if (mounted) setState(() { items = cached; loading = false; });
      return;
    }

    try {
      final endpoint = catToFetch != null ? '/api/menu/public/by-business-type?type=$catToFetch&limit=100&page=1' : '/api/menu/public/all-products?limit=100&page=1';
      final res = await Api.get(endpoint);
      if (res != null) {
        final data = (res is Map && res['data'] != null) ? res['data'] : res;
        final fetchedItems = (data is List) 
            ? data.whereType<Map>().toList() 
            : (data is Map && data['items'] is List ? (data['items'] as List).whereType<Map>().toList() : []);
        setFeaturedCached(catToFetch, fetchedItems);
        if (mounted) setState(() { items = fetchedItems; loading = false; });
      } else {
        if (mounted) setState(() { items = []; loading = false; });
      }
    } catch (e) {
      if (mounted) setState(() { error = "Failed to load featured products"; loading = false; });
    }
  }

  // MultiProvider state


  bool checkIsInCart(String id) {
    return context.read<CartContext>().isInCart(id);
  }

  int getItemQuantity(String id) {
    return context.read<CartContext>().getItemQuantity(id);
  }

  bool checkIsInWishlist(String id) {
    return context.read<WishlistContext>().isInWishlist(id);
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

    // Direct Add (Assuming store is open for simplicity in featured, can add isStoreOpenByTime if needed)
    await cartCtx.addToCart(
      productId: item['_id'],
      restaurantId: businessId,
      restaurantName: businessName,
      looseQuantity: looseQuantity,
      itemDetails: item,
    );
  }

  void handleToggleWishlist(Map<String, dynamic> item) async {
    final res = await context.read<WishlistContext>().toggleWishlist(item['_id'] ?? item['id']);
    if (res['success']) {
      Fluttertoast.showToast(msg: res['message']);
    }
  }

  void handleIncrement(Map<String, dynamic> item) {
    final cartCtx = context.read<CartContext>();
    final itemId = item['_id'];
    if (cartCtx.carts.isEmpty) return;
    final cartItems = cartCtx.carts[0]['items'] as List;
    final cartItem = cartItems.firstWhere((ci) => ci['itemId'] == itemId, orElse: () => null);
    if (cartItem != null) {
      cartCtx.updateQuantity(cartItem['_id'], (cartItem['quantity'] as int) + 1);
    }
  }

  void handleDecrement(Map<String, dynamic> item) {
    final cartCtx = context.read<CartContext>();
    final itemId = item['_id'];
    if (cartCtx.carts.isEmpty) return;
    final cartItems = cartCtx.carts[0]['items'] as List;
    final cartItem = cartItems.firstWhere((ci) => ci['itemId'] == itemId, orElse: () => null);
    if (cartItem != null) {
      final newQty = (cartItem['quantity'] as int) - 1;
      if (newQty <= 0) {
        cartCtx.removeLineItem(cartItem['_id']);
      } else {
        cartCtx.updateQuantity(cartItem['_id'], newQty);
      }
    }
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
    context.watch<CartContext>();
    context.watch<WishlistContext>();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                GestureDetector(
                  onTap: () {
                    NavUtils.pushNamedDebounced(
                      context, 
                      MobileCollectionProductsPage.routeName,
                      arguments: {'type': 'featured'}
                    );
                  },
                  child: Row(
                    children: const [
                      Text("Featured Products", style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Colors.orange)),
                      SizedBox(width: 4),
                      Icon(Icons.chevron_right, size: 14, color: Colors.orange),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.only(left: 12),
                    child: Row(
                      children: categories.map((cat) {
                        final isActive = activeCategory == cat['value'];
                        return GestureDetector(
                          onTap: () {
                            setState(() => activeCategory = cat['value']);
                            _fetchItems(category: cat['value']);
                          },
                          child: Container(
                            margin: const EdgeInsets.only(right: 6),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: isActive ? Colors.orange : Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(20)
                            ),
                            child: Text(cat['label']!, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: isActive ? Colors.white : Colors.grey.shade600)),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => handleHorizontalScroll(true),
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300), shape: BoxShape.circle),
                        child: const Icon(Icons.chevron_left, size: 18, color: Colors.grey),
                      ),
                    ),
                    const SizedBox(width: 4),
                    GestureDetector(
                      onTap: () => handleHorizontalScroll(false),
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300), shape: BoxShape.circle),
                        child: const Icon(Icons.chevron_right, size: 18, color: Colors.grey),
                      ),
                    ),
                  ],
                )
              ],
            ),
          ),

          // Loading
          if (loading)
             Padding(
               padding: const EdgeInsets.only(left: 16.0, top: 8.0),
               child: SizedBox(
                height: 350, // Match 2 rows of product cards
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const NeverScrollableScrollPhysics(),
                    child: Row(
                      children: List.generate(4, (index) => Container(
                        width: 115, margin: const EdgeInsets.only(right: 12),
                        decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(16)),
                      )),
                    ),
                  ),
               ),
             ),
             
          // Error
          if (!loading && error != null)
             Center(child: Padding(
               padding: const EdgeInsets.all(24.0),
               child: Column(
                 children: [
                   const Icon(Icons.warning, color: Colors.orange, size: 32),
                   Text(error!, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                   TextButton(onPressed: () => _fetchItems(), child: const Text("Try Again", style: TextStyle(color: Colors.orange)))
                 ],
               ),
             )),

          // Products Grid Array
          if (!loading && error == null && items.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 16.0, top: 4.0, bottom: 8.0),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    height: 400, // Increased from 370 to prevent overflow
                    child: ListView.builder(
                      controller: _scrollController,
                      scrollDirection: Axis.horizontal,
                      itemCount: (items.length / 2).ceil(),
                      itemBuilder: (context, index) {
                        final productIndex = index * 2;
                        return Padding(
                          padding: const EdgeInsets.only(right: 12.0),
                          child: Column(
                            children: [
                              FeaturedMobileProductCard(
                                item: items[productIndex], onAddToCart: handleAddToCart, 
                                onIncrement: handleIncrement, onDecrement: handleDecrement, 
                                checkIsInCart: checkIsInCart, getItemQuantity: getItemQuantity, 
                                isUpdating: (id) => false,
                                checkIsInWishlist: checkIsInWishlist,
                                onToggleWishlist: handleToggleWishlist,
                              ),
                              const SizedBox(height: 12),
                              if (productIndex + 1 < items.length)
                                FeaturedMobileProductCard(
                                  item: items[productIndex + 1], onAddToCart: handleAddToCart, 
                                  onIncrement: handleIncrement, onDecrement: handleDecrement, 
                                  checkIsInCart: checkIsInCart, getItemQuantity: getItemQuantity, 
                                  isUpdating: (id) => false,
                                  checkIsInWishlist: checkIsInWishlist,
                                  onToggleWishlist: handleToggleWishlist,
                                )
                              else
                                const SizedBox(height: 180, width: 115)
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
                    right: 16,
                    child: _buildArrow(false),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 16),
          Center(
            child: GestureDetector(
              onTap: () {
                NavUtils.pushNamedDebounced(
                  context, 
                  MobileCollectionProductsPage.routeName,
                  arguments: {'type': 'featured'}
                );
              },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Text("View All Featured Products", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.orange)),
                  SizedBox(width: 4),
                  Icon(Icons.chevron_right, size: 16, color: Colors.orange),
                ],
              ),
            ),
          ),
        ],
      ),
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
