import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../api/api.dart';
import '../../context/cart_context.dart';
import '../../context/wishlist_context.dart';
import '../../utils/nav_utils.dart';
import '../../widgets/modern_product_card.dart';
import '../mobile_collection_products_page.dart';

// ── Configuration ─────────────────────────────────────────────────────────
const int hotSellingCacheTtlMs = 60000;
final Map<String, Map<String, dynamic>> hotSellingCache = {};

List<dynamic>? getHotSellingCached(String? category) {
  final key = category ?? "all";
  final e = hotSellingCache[key];
  if (e == null || DateTime.now().millisecondsSinceEpoch - (e['ts'] as int) > hotSellingCacheTtlMs) return null;
  return e['data'] as List<dynamic>;
}

void setHotSellingCached(String? category, List<dynamic> data) {
  final key = category ?? "all";
  hotSellingCache[key] = {'data': data, 'ts': DateTime.now().millisecondsSinceEpoch};
}

// ── Helpers ───────────────────────────────────────────────────────────────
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


// ── Product Card ──────────────────────────────────────────────────────────
class MobileHotSellingProductCard extends StatefulWidget {
  final Map<String, dynamic> item;
  final Function(Map<String, dynamic>, double?) onAddToCart;
  final Function(Map<String, dynamic>) onIncrement;
  final Function(Map<String, dynamic>) onDecrement;
  final bool Function(String) checkIsInCart;
  final int Function(String) getItemQuantity;
  final bool Function(String) isUpdating;
  final bool Function(String) isInWishlist;
  final Function(Map<String, dynamic>) toggleWishlist;

  const MobileHotSellingProductCard({
    super.key, 
    required this.item, 
    required this.onAddToCart,
    required this.onIncrement,
    required this.onDecrement,
    required this.checkIsInCart,
    required this.getItemQuantity,
    required this.isUpdating,
    required this.isInWishlist,
    required this.toggleWishlist,
  });

  @override
  State<MobileHotSellingProductCard> createState() => _MobileHotSellingProductCardState();
}

class _MobileHotSellingProductCardState extends State<MobileHotSellingProductCard> {
  bool isAdding = false;

  void triggerAdd(double? qty) async {
    setState(() => isAdding = true);
    await widget.onAddToCart(widget.item, qty);
    if (mounted) setState(() => isAdding = false);
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final String itemId = (item['_id'] ?? item['id'] ?? '').toString();
    final isLoose = item['loose'] == true;
    
    bool inCart = widget.checkIsInCart(itemId);
    int quantity = widget.getItemQuantity(itemId);
    bool updating = widget.isUpdating(itemId);
    bool inWishlist = widget.isInWishlist(itemId);

    return ModernProductCard(
      item: item,
      businessType: (item['businessType'] ?? item['type'] ?? '').toString(),
      isInWishlist: inWishlist,
      quantity: quantity,
      isUpdating: updating,
      onTap: () => NavUtils.pushNamedDebounced(context, '/product/$itemId', arguments: {'productId': itemId}),
      onToggleWishlist: () => widget.toggleWishlist(item),
      onAdd: () {
        if (isLoose && !inCart) {
          showLooseItemModal(context, item, (q) => triggerAdd(q));
        } else {
          triggerAdd(null);
        }
      },
      onIncrement: () => widget.onIncrement(item),
      onDecrement: () => widget.onDecrement(item),
    );
  }
}

// ── Main Section Component ──────────────────────────────────────────────────
class MobileHotSellingSection extends StatefulWidget {
  final String? activeCategory;

  const MobileHotSellingSection({super.key, this.activeCategory});

  @override
  State<MobileHotSellingSection> createState() => _MobileHotSellingSectionState();
}

class _MobileHotSellingSectionState extends State<MobileHotSellingSection> {
  List<dynamic> items = [];
  bool loading = true;
  String? error;
  Map<String, bool> updatingQuantity = {};
  
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _fetchItems();
  }

  @override
  void didUpdateWidget(covariant MobileHotSellingSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activeCategory != widget.activeCategory) {
      _fetchItems(widget.activeCategory);
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _fetchItems([String? category]) async {
    if (mounted) setState(() { loading = true; error = null; });
    
    final catToFetch = category ?? widget.activeCategory;
    final cached = getHotSellingCached(catToFetch);
    if (cached != null) {
      if (mounted) setState(() { items = cached; loading = false; });
      return;
    }

    try {
      final endpoint = catToFetch != null 
          ? '/api/products/hot-selling?limit=100&category=$catToFetch' 
          : '/api/products/hot-selling?limit=100';
          
      final res = await Api.get(endpoint);
      if (res != null) {
        final data = (res is Map && res['data'] != null) ? res['data'] : res;
        final fetchedItems = (data is List) 
            ? data.whereType<Map>().toList() 
            : (data is Map && data['items'] is List ? (data['items'] as List).whereType<Map>().toList() : []);
        setHotSellingCached(catToFetch, fetchedItems);
        if (mounted) setState(() { items = fetchedItems; loading = false; });
      } else {
        if (mounted) setState(() { items = []; loading = false; });
      }
    } catch (e) {
      if (mounted) setState(() { error = "Failed to load hot selling products"; loading = false; });
    }
  }

  void handleHorizontalScroll(bool left) {
    if (_scrollController.hasClients) {
      final offset = _scrollController.offset + (left ? -250 : 250);
      _scrollController.animateTo(
        offset.clamp(0.0, _scrollController.position.maxScrollExtent),
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  // ── Mock Cart Methods ──
  bool checkIsInCart(String id) {
    return context.read<CartContext>().isInCart(id);
  }

  int getItemQuantity(String id) {
    return context.read<CartContext>().getItemQuantity(id);
  }

  bool isInWishlist(String id) {
    return context.read<WishlistContext>().isInWishlist(id);
  }

  void toggleWishlist(Map<String, dynamic> item) {
    final String id = (item['_id'] ?? '').toString();
    if (id.isEmpty) return;
    context.read<WishlistContext>().toggleWishlist(id.toString());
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
          productId: item['_id']?.toString(),
          restaurantId: businessId?.toString(),
          restaurantName: businessName?.toString(),
          looseQuantity: looseQuantity,
          itemDetails: item,
        );
      });
      return;
    }

    // Direct Add
    await cartCtx.addToCart(
      productId: item['_id']?.toString(),
      restaurantId: businessId?.toString(),
      restaurantName: businessName?.toString(),
      looseQuantity: looseQuantity,
      itemDetails: item,
    );
  }

  void handleIncrement(Map<String, dynamic> item) {
    final cartCtx = context.read<CartContext>();
    final String itemId = (item['_id'] ?? '').toString();
    cartCtx.incrementItem(itemId);
  }

  void handleDecrement(Map<String, dynamic> item) {
    final cartCtx = context.read<CartContext>();
    final String itemId = (item['_id'] ?? '').toString();
    cartCtx.decrementItem(itemId);
  }

  @override
  Widget build(BuildContext context) {
    // Watch the contexts
    context.watch<CartContext>();
    context.watch<WishlistContext>();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Hot Selling", style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Colors.orange)),
              ],
            ),
          ),

          // Loading Skeleton
          if (loading)
            Padding(
              padding: const EdgeInsets.only(left: 16.0),
              child: SizedBox(
                height: 460, // Match new height
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const NeverScrollableScrollPhysics(),
                  child: Row(
                    children: List.generate(4, (index) => Container(
                      width: 140, height: 220, margin: const EdgeInsets.only(right: 12),
                      decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(18)),
                    )),
                  ),
                ),
              ),
            ),
             
          // Error State
          if (!loading && error != null)
            Center(child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                children: [
                  const Icon(Icons.warning, color: Colors.orange, size: 32),
                  const SizedBox(height: 8),
                  Text(error!, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                  TextButton(onPressed: () => _fetchItems(), child: const Text("Try Again", style: TextStyle(color: Colors.orange)))
                ],
              ),
            )),

          // Empty State
          if (!loading && error == null && items.isEmpty)
             Center(child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                children: [
                  Icon(Icons.auto_awesome, color: Colors.orange.shade300, size: 32),
                  const SizedBox(height: 8),
                  const Text("No hot selling products found", style: TextStyle(fontSize: 12, color: Colors.grey)),
                  OutlinedButton.icon(
                    onPressed: () => _fetchItems(),
                    icon: Icon(Icons.refresh, size: 14, color: Colors.orange.shade600),
                    label: Text("Refresh", style: TextStyle(color: Colors.orange.shade600, fontSize: 12)),
                    style: OutlinedButton.styleFrom(side: BorderSide(color: Colors.orange.shade300), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                  )
                ],
              ),
            )),

          // Products Horizontal Scrolling Grid
          if (!loading && error == null && items.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 16.0, top: 4.0, bottom: 8.0),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    height: 480, // Increased from 460 to prevent overflow
                    child: ListView.builder(
                      controller: _scrollController,
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      itemCount: (items.length / 2).ceil(),
                      itemBuilder: (context, index) {
                        final productIndex = index * 2;
                        return Padding(
                          padding: const EdgeInsets.only(right: 12.0),
                          child: Column(
                            mainAxisSize: MainAxisSize.min, // prevent stretching
                            children: [
                              SizedBox(
                                height: 220,
                                width: 140,
                                child: MobileHotSellingProductCard(
                                  item: items[productIndex], onAddToCart: handleAddToCart, 
                                  onIncrement: handleIncrement, onDecrement: handleDecrement, 
                                  checkIsInCart: checkIsInCart, getItemQuantity: getItemQuantity, 
                                  isUpdating: (id) => updatingQuantity[id.toString()] ?? false,
                                  isInWishlist: isInWishlist, toggleWishlist: toggleWishlist,
                                ),
                              ),
                              const SizedBox(height: 12),
                              if (productIndex + 1 < items.length)
                                SizedBox(
                                  height: 220,
                                  width: 140,
                                  child: MobileHotSellingProductCard(
                                    item: items[productIndex + 1], onAddToCart: handleAddToCart, 
                                    onIncrement: handleIncrement, onDecrement: handleDecrement, 
                                    checkIsInCart: checkIsInCart, getItemQuantity: getItemQuantity, 
                                    isUpdating: (id) => updatingQuantity[id.toString()] ?? false,
                                    isInWishlist: isInWishlist, toggleWishlist: toggleWishlist,
                                  ),
                                )
                              else
                                const SizedBox(height: 220, width: 140) // empty placeholder to preserve layout height
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  
                  // Left Arrow
                  Positioned(
                    left: 4,
                    child: GestureDetector(
                      onTap: () => handleHorizontalScroll(true),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.95),
                          shape: BoxShape.circle,
                          boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))],
                          border: Border.all(color: Colors.grey.shade200)
                        ),
                        child: const Icon(Icons.chevron_left, size: 20, color: Colors.black87),
                      ),
                    ),
                  ),

                  // Right Arrow
                  Positioned(
                    right: 4,
                    child: GestureDetector(
                      onTap: () => handleHorizontalScroll(false),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.95),
                          shape: BoxShape.circle,
                          boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))],
                          border: Border.all(color: Colors.grey.shade200)
                        ),
                        child: const Icon(Icons.chevron_right, size: 20, color: Colors.black87),
                      ),
                    ),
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
                  arguments: {'type': 'hot-selling'}
                );
              },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Text("View All Hot Selling Products", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.orange)),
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

}
