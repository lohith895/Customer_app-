import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'dart:async';

import '../context/cart_context.dart';
import '../context/wishlist_context.dart';
import '../api/api.dart';
import '../utils/image_utils.dart';
import '../utils/nav_utils.dart';
import '../widgets/floating_product_action_bar.dart';
import '../widgets/modern_product_card.dart';
import '../widgets/modals/order_via_chat_modal.dart';

// --- Helpers ---
final RegExp _usCountryRegExp = RegExp(r'\bunited states\b|\busa\b|\bu\.s\.a\b|\bu\.s\b');

bool isUSCountry(String? value) {
  if (value == null) return false;
  final n = value.trim().toLowerCase();
  return _usCountryRegExp.hasMatch(n);
}

String resolveCurrency(dynamic item) {
  return isUSCountry(item['restaurantCountry'] ?? item['country']) ? "\$" : "₹";
}

double calcLoosePrice(double base, int qty) {
  return double.parse(((base * qty) / 1000).toStringAsFixed(2));
}

String getQtyLabel(int v, String? unit) {
  final u = (unit ?? "").toLowerCase();
  if (["ltr", "l", "liter", "ml"].contains(u)) {
    return v >= 1000 ? "${(v / 1000).toStringAsFixed(1)} L" : "$v ml";
  }
  return v >= 1000 ? "${(v / 1000).toStringAsFixed(1)} kg" : "$v g";
}

class MobileSubcategoryProductsPage extends StatefulWidget {
  final String? categoryName;
  final Map<String, dynamic>? initialData;

  const MobileSubcategoryProductsPage({
    super.key,
    this.categoryName,
    this.initialData,
  });

  @override
  State<MobileSubcategoryProductsPage> createState() => _MobileSubcategoryProductsPageState();
}

class _MobileSubcategoryProductsPageState extends State<MobileSubcategoryProductsPage> {
  bool isLoading = true;
  List<dynamic> allProducts = [];
  String activeSubcategory = "";
  String viewMode = "image"; // "image" or "list"
  
  // Filters
  String priceRange = '';
  String minPrice = '';
  String maxPrice = '';
  int discountThreshold = 0;

  // Conflict states
  dynamic cartConflict;
  dynamic pendingItem;
  bool isResetting = false;

  @override
  void initState() {
    super.initState();
    activeSubcategory = widget.initialData?['subcategoryName'] ?? "";
    _fetchProducts();
  }

  Future<void> _fetchProducts() async {
    setState(() => isLoading = true);
    try {
      final businessType = widget.initialData?['businessType'] ?? widget.categoryName ?? "grocery";
      final res = await Api.get('/api/menu/public/by-business-type?type=$businessType&limit=200&page=1');
      if (mounted && res != null) {
        final data = res['data'];
        setState(() {
          allProducts = data is List ? data : (data?['items'] ?? []);
        });
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error loading products");
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  List<dynamic> get filteredProducts {
    // 1. Subcategory filter
    final subfiltered = allProducts.where((p) {
      if (activeSubcategory.isEmpty) return true;
      final productSub = (p['subcategory'] ?? p['subCategory'] ?? p['category'] ?? p['type'] ?? "").toString().toLowerCase().trim();
      final needle = activeSubcategory.toLowerCase().trim();
      return productSub.contains(needle) || needle.contains(productSub);
    }).toList();

    // 2. Price/Discount filter
    return subfiltered.where((p) {
      final price = double.tryParse((p['salePrice'] ?? p['totalPrice'] ?? p['price'] ?? 0).toString()) ?? 0.0;
      final discount = double.tryParse((p['discount'] ?? 0).toString()) ?? 0.0;

      if (minPrice.isNotEmpty && price < double.parse(minPrice)) return false;
      if (maxPrice.isNotEmpty && price > double.parse(maxPrice)) return false;

      if (priceRange.isNotEmpty) {
        if (priceRange == "under-100" && price >= 100) return false;
        if (priceRange == "100-500" && (price < 100 || price > 500)) return false;
        if (priceRange == "500-1000" && (price < 500 || price > 1000)) return false;
        if (priceRange == "1000-5000" && (price < 1000 || price > 5000)) return false;
        if (priceRange == "above-5000" && price <= 5000) return false;
      }

      if (discountThreshold > 0 && discount < discountThreshold) return false;

      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final businessType = widget.initialData?['businessType'] ?? widget.categoryName ?? "grocery";
    final categoryTitle = widget.initialData?['categoryTitle'] ?? businessType;
    final siblingSubcategories = widget.initialData?['siblingSubcategories'] as List? ?? [];

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(categoryTitle),
            Expanded(
              child: Row(
                children: [
                  _buildSidebar(businessType),
                  Expanded(
                    child: Container(
                      color: Colors.grey.shade50,
                      child: Column(
                        children: [
                          if (siblingSubcategories.isNotEmpty) _buildSubcategoryTabs(siblingSubcategories),
                          Expanded(
                            child: isLoading 
                              ? _buildSkeletonGrid()
                              : viewMode == "list" 
                                ? _buildProductList(businessType)
                                : _buildProductGrid(businessType),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      // Overlay Modals
      floatingActionButton: Stack(
        children: [
          if (cartConflict != null) _buildCartConflictOverlay(),
          
          // Floating Action Bar for all
          Positioned(
            bottom: 20,
            left: 0,
            right: 0,
            child: FloatingProductActionBar(
              showTooltipInitially: true,
              viewMode: viewMode,
              onViewModeChanged: (v) => setState(() => viewMode = v),
              onSortTap: () => Fluttertoast.showToast(msg: "Sort coming soon!"),
              onFilterTap: () => _showFilterDrawer(),
              onOrderChatTap: () {
                showDialog(
                  context: context,
                  barrierDismissible: true,
                  builder: (context) => OrderViaChatModal(
                    restaurantId: widget.initialData?['businessId'] ?? widget.initialData?['_id'] ?? "",
                    restaurantName: widget.initialData?['businessName'] ?? widget.initialData?['name'] ?? "Store",
                    ownerId: widget.initialData?['ownerId'] ?? widget.initialData?['userId'],
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    );
  }

  Widget _buildHeader(String title) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Colors.grey.shade100)),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade200),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.arrow_back, size: 20),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "$title${activeSubcategory.isNotEmpty ? " / $activeSubcategory" : ""}",
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (!isLoading) Text(
                  "${filteredProducts.length} product${filteredProducts.length != 1 ? 's' : ''} found",
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => _showFilterDrawer(),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: (priceRange.isNotEmpty || minPrice.isNotEmpty || maxPrice.isNotEmpty || discountThreshold > 0) 
                  ? Colors.orange.shade50 
                  : Colors.white,
                border: Border.all(color: Colors.grey.shade100),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4)],
              ),
              child: Icon(
                LucideIcons.slidersHorizontal, 
                size: 20, 
                color: (priceRange.isNotEmpty || minPrice.isNotEmpty || maxPrice.isNotEmpty || discountThreshold > 0) 
                  ? Colors.orange 
                  : Colors.grey.shade600
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebar(String activeId) {
    final categories = [
      {'id': 'grocery', 'label': 'Grocery', 'icon': LucideIcons.shoppingBag, 'color': const Color(0xFF10B981), 'bgColor': const Color(0xFFECFDF5)},
      {'id': 'pharmacy', 'label': 'Medicine', 'icon': LucideIcons.pill, 'color': Colors.blue, 'bgColor': const Color(0xFFEFF6FF)},
      {'id': 'restaurant', 'label': 'Food', 'icon': LucideIcons.utensils, 'color': Colors.orange, 'bgColor': const Color(0xFFFFF7ED)},
      {'id': 'deals', 'label': 'Deals', 'icon': LucideIcons.percent, 'color': Colors.red, 'bgColor': const Color(0xFFFEF2F2)},
    ];

    return Container(
      width: 80,
      color: Colors.grey.shade50,
      child: ListView.builder(
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final cat = categories[index];
          final isActive = activeId == cat['id'];
          return GestureDetector(
            onTap: () => NavUtils.pushNamedDebounced(context, '/categories', arguments: {'preSelect': cat['id']}),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
              decoration: BoxDecoration(
                color: isActive ? Colors.white : Colors.transparent,
                border: Border(
                  left: BorderSide(color: isActive ? Colors.orange : Colors.transparent, width: 4),
                  bottom: BorderSide(color: Colors.grey.shade100),
                ),
              ),
              child: Column(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: isActive ? cat['bgColor'] as Color : Colors.white,
                      borderRadius: BorderRadius.circular(15),
                      boxShadow: isActive ? null : [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 2)],
                    ),
                    child: Icon(cat['icon'] as IconData, size: 22, color: isActive ? cat['color'] as Color : Colors.grey),
                  ),
                  const SizedBox(height: 6),
                  Text(cat['label'] as String, style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: isActive ? Colors.black : Colors.grey), textAlign: TextAlign.center),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSubcategoryTabs(List<dynamic> subcategories) {
    return Container(
      height: 50,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: subcategories.length,
        itemBuilder: (context, index) {
          final sub = subcategories[index];
          final isActive = sub['name'] == activeSubcategory;
          return GestureDetector(
            onTap: () => setState(() => activeSubcategory = sub['name']),
            child: Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isActive ? Colors.orange : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: isActive ? Colors.orange : Colors.grey.shade200),
                boxShadow: isActive ? [BoxShadow(color: Colors.orange.withValues(alpha: 0.2), blurRadius: 4, offset: const Offset(0, 2))] : null,
              ),
              child: Text(
                sub['name'],
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: isActive ? Colors.white : Colors.grey.shade600),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildProductGrid(String businessType) {
    final products = filteredProducts;
    if (products.isEmpty) return _buildEmptyState();

    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.65,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: products.length,
      itemBuilder: (context, index) => _ProductCard(
        item: products[index], 
        businessType: businessType,
        onAdd: (item, [qty]) => _handleAddToCart(item, qty),
      ),
    );
  }

  Widget _buildProductList(String businessType) {
    final products = filteredProducts;
    if (products.isEmpty) return _buildEmptyState();

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: products.length,
      itemBuilder: (context, index) => _ProductListTile(
        item: products[index],
        businessType: businessType,
        onAdd: (item, [qty]) => _handleAddToCart(item, qty),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(LucideIcons.shoppingBag, size: 64, color: Colors.grey.shade200),
          const SizedBox(height: 16),
          const Text("No products found", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
          Text(activeSubcategory.isNotEmpty ? "in \"$activeSubcategory\"" : "", style: const TextStyle(fontSize: 12, color: Colors.grey)),
        ],
      ),
    );
  }

  void _handleAddToCart(dynamic item, [int? looseQty]) {
    final cartCtx = context.read<CartContext>();
    final businessId = item['businessId'] ?? item['restaurantId'];
    final existingStore = cartCtx.restaurantId;

    if (existingStore != null && existingStore.toString() != businessId.toString()) {
      setState(() {
        cartConflict = {
          'existingName': cartCtx.restaurantName ?? "another store",
          'newName': item['businessName'] ?? "this store"
        };
        pendingItem = {'item': item, 'looseQty': looseQty};
      });
      return;
    }

    if (item['loose'] == true && looseQty == null) {
      _showLooseModal(item);
    } else {
      final price = double.tryParse((item['salePrice'] ?? item['totalPrice'] ?? item['price'] ?? 0).toString()) ?? 0.0;
      final String? rId = (businessId is Map) ? businessId['_id']?.toString() : businessId?.toString();
      if (rId == "[object Object]") { /* handle error if needed, but the backend fix also covers this */ }

      cartCtx.addToCart(
        restaurantId: rId,
        restaurantName: item['businessName'] ?? item['restaurantName'] ?? "Store",
        items: [{
          'itemId': item['_id']?.toString(), 
          'name': item['name'], 
          'price': price, 
          'totalPrice': price,
          'quantity': 1,
          'loose': item['loose'] == true,
          'unitValue': looseQty ?? item['unitValue'] ?? 1,
        }],
        serviceType: item['orderType'] ?? "delivery",
        paymentModes: (item['paymentModesAccepted'] as List?)?.cast<String>() ?? [],
        businessType: widget.initialData?['businessType'] ?? widget.categoryName ?? "grocery",
        pincode: item['pincode'] ?? "",
        country: item['restaurantCountry'] ?? "India",
        itemDetails: item,
      );
      Fluttertoast.showToast(msg: "Added to cart!");
    }
  }

  void _showLooseModal(dynamic item) {
    showDialog(
      context: context,
      builder: (context) => _LooseModal(
        item: item,
        onConfirm: (qty) {
          Navigator.pop(context);
          _handleAddToCart(item, qty);
        },
      ),
    );
  }

  void _showFilterDrawer() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
      builder: (context) => _FilterDrawer(
        initialFilters: {
          'priceRange': priceRange,
          'minPrice': minPrice,
          'maxPrice': maxPrice,
          'discount': discountThreshold,
        },
        onApply: (f) {
          setState(() {
            priceRange = f['priceRange'];
            minPrice = f['minPrice'];
            maxPrice = f['maxPrice'];
            discountThreshold = f['discount'];
          });
        },
      ),
    );
  }

  Widget _buildSkeletonGrid() {
    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: 0.7, crossAxisSpacing: 10, mainAxisSpacing: 10),
      itemCount: 6,
      itemBuilder: (context, index) => Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15)),
        child: Column(
          children: [
            Expanded(child: Container(color: Colors.grey.shade100)),
            Padding(padding: const EdgeInsets.all(8), child: Column(children: [Container(height: 10, color: Colors.grey.shade100), const SizedBox(height: 4), Container(height: 10, width: 40, color: Colors.grey.shade100)]))
          ],
        ),
      ),
    );
  }

  Widget _buildCartConflictOverlay() {
    return Container(
      color: Colors.black54,
      alignment: Alignment.center,
      child: Container(
        margin: const EdgeInsets.all(32),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(LucideIcons.alertTriangle, color: Colors.orange, size: 48),
            const SizedBox(height: 16),
            const Text("Replace cart items?", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Text("Your cart contains items from \"${cartConflict['existingName']}\". Replace with items from \"${cartConflict['newName']}\"?", textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(child: TextButton(onPressed: () => setState(() => cartConflict = null), child: const Text("CANCEL"))),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      setState(() => isResetting = true);
                      await context.read<CartContext>().clearCart();
                      setState(() { isResetting = false; cartConflict = null; });
                      if (pendingItem != null) _handleAddToCart(pendingItem['item'], pendingItem['looseQty']);
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
                    child: isResetting ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Text("RESET", style: TextStyle(color: Colors.white)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  final dynamic item;
  final String businessType;
  final Function(dynamic, [int?]) onAdd;

  const _ProductCard({required this.item, required this.businessType, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final wishlist = context.watch<WishlistContext>();
    final cart = context.watch<CartContext>();
    final id = (item['_id'] ?? item['id']).toString();

    return ModernProductCard(
      item: item,
      businessType: businessType,
      isInWishlist: wishlist.isInWishlist(id),
      quantity: cart.getItemQuantity(id),
      onTap: () => NavUtils.pushNamedDebounced(context, '/product/$id', arguments: {'productId': id}),
      onToggleWishlist: () => wishlist.toggleWishlist(id),
      onAdd: () => onAdd(item),
      onIncrement: () {
        final cartItemId = cart.getCartItemId(id);
        if (cartItemId != null) cart.updateCartItem(cartItemId, cart.getItemQuantity(id) + 1);
      },
      onDecrement: () {
        final cartItemId = cart.getCartItemId(id);
        if (cartItemId != null) {
          final q = cart.getItemQuantity(id);
          if (q > 1) {
            cart.updateCartItem(cartItemId, q - 1);
          } else {
            cart.removeCartItem(cartItemId);
          }
        }
      },
    );
  }
}

class _ProductListTile extends StatelessWidget {
  final dynamic item;
  final String businessType;
  final Function(dynamic, [int?]) onAdd;

  const _ProductListTile({required this.item, required this.businessType, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final wishlist = context.watch<WishlistContext>();
    final cart = context.watch<CartContext>();
    final id = (item['_id'] ?? item['id']).toString();
    final isInWishlist = wishlist.isInWishlist(id);
    final price = double.tryParse((item['salePrice'] ?? item['totalPrice'] ?? item['price'] ?? 0).toString()) ?? 0.0;
    final img = ImageUtils.extractImageUrl(item);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: ImageUtils.buildImage(img, width: 80, height: 80, fit: BoxFit.cover),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item['name'] ?? "", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 4),
                Text("₹${price.toStringAsFixed(0)}", style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.orange)),
              ],
            ),
          ),
          Column(
            children: [
              IconButton(
                icon: Icon(isInWishlist ? Icons.favorite : Icons.favorite_border, color: isInWishlist ? Colors.red : Colors.grey),
                onPressed: () => wishlist.toggleWishlist(id),
              ),
              _buildCartControl(context, cart, id),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCartControl(BuildContext context, CartContext cart, String id) {
    final qty = cart.getItemQuantity(id);
    if (qty > 0) {
      return Row(
        children: [
          IconButton(icon: const Icon(Icons.remove_circle_outline), onPressed: () {
            final cartId = cart.getCartItemId(id);
            if (cartId != null) cart.updateCartItem(cartId, qty - 1);
          }),
          Text("$qty"),
          IconButton(icon: const Icon(Icons.add_circle_outline), onPressed: () {
            final cartId = cart.getCartItemId(id);
            if (cartId != null) cart.updateCartItem(cartId, qty + 1);
          }),
        ],
      );
    }
    return ElevatedButton(onPressed: () => onAdd(item), child: const Text("ADD"));
  }
}

class _LooseModal extends StatefulWidget {
  final dynamic item;
  final Function(int) onConfirm;

  const _LooseModal({required this.item, required this.onConfirm});

  @override
  State<_LooseModal> createState() => _LooseModalState();
}

class _LooseModalState extends State<_LooseModal> {
  int? selected;
  final List<int> defaultOpts = [100, 250, 500, 750, 1000];

  @override
  void initState() {
    super.initState();
    final opts = widget.item['customQuantityOptions'] as List? ?? defaultOpts;
    selected = opts[0];
  }

  @override
  Widget build(BuildContext context) {
    final opts = widget.item['customQuantityOptions'] as List? ?? defaultOpts;
    final basePrice = double.tryParse((widget.item['salePrice'] ?? widget.item['price'] ?? 0).toString()) ?? 0.0;
    final currency = resolveCurrency(widget.item);

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Row(children: [Icon(LucideIcons.scale, color: Colors.green), SizedBox(width: 8), Text("Select Quantity", style: TextStyle(fontSize: 18))]),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: opts.map((opt) {
            final active = selected == opt;
            final price = calcLoosePrice(basePrice, opt);
            return GestureDetector(
              onTap: () => setState(() => selected = opt),
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: active ? Colors.green.shade50 : Colors.white,
                  border: Border.all(color: active ? Colors.green : Colors.grey.shade200),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(getQtyLabel(opt, widget.item['unit']), style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text("$currency${price.toStringAsFixed(2)}"),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text("CANCEL")),
        ElevatedButton(
          onPressed: () => widget.onConfirm(selected!),
          style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
          child: const Text("ADD TO CART", style: TextStyle(color: Colors.white)),
        ),
      ],
    );
  }
}

class _FilterDrawer extends StatefulWidget {
  final Map<String, dynamic> initialFilters;
  final Function(Map<String, dynamic>) onApply;

  const _FilterDrawer({required this.initialFilters, required this.onApply});

  @override
  State<_FilterDrawer> createState() => _FilterDrawerState();
}

class _FilterDrawerState extends State<_FilterDrawer> {
  late String priceRange;
  late String minPrice;
  late String maxPrice;
  late int discount;

  @override
  void initState() {
    super.initState();
    priceRange = widget.initialFilters['priceRange'];
    minPrice = widget.initialFilters['minPrice'];
    maxPrice = widget.initialFilters['maxPrice'];
    discount = widget.initialFilters['discount'];
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Filters", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              TextButton(
                onPressed: () => setState(() {
                  priceRange = ''; minPrice = ''; maxPrice = ''; discount = 0;
                }),
                child: const Text("Clear all", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Text("PRICE RANGE", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _buildPriceInput("Min", minPrice, (v) => setState(() { minPrice = v; priceRange = ''; }))),
              const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Text("-")),
              Expanded(child: _buildPriceInput("Max", maxPrice, (v) => setState(() { maxPrice = v; priceRange = ''; }))),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8, runSpacing: 8,
            children: [
              _buildFilterTag("Under ₹100", "under-100"),
              _buildFilterTag("₹100 - ₹500", "100-500"),
              _buildFilterTag("₹500 - ₹1000", "500-1000"),
            ],
          ),
          const SizedBox(height: 24),
          const Text("DISCOUNT", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [10, 20, 30, 50].map((pct) {
              final active = discount == pct;
              return GestureDetector(
                onTap: () => setState(() => discount = active ? 0 : pct),
                child: Chip(
                  label: Text("$pct% or more"),
                  backgroundColor: active ? Colors.orange : Colors.grey.shade100,
                  labelStyle: TextStyle(color: active ? Colors.white : Colors.black, fontSize: 12),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                widget.onApply({
                  'priceRange': priceRange,
                  'minPrice': minPrice,
                  'maxPrice': maxPrice,
                  'discount': discount,
                });
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE8BC8E), padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              child: const Text("Apply filters", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPriceInput(String label, String value, Function(String) onChange) {
    return Container(
      decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(12)),
      child: TextField(
        keyboardType: TextInputType.number,
        onChanged: onChange,
        controller: TextEditingController(text: value)..selection = TextSelection.fromPosition(TextPosition(offset: value.length)),
        decoration: InputDecoration(
          prefixText: "₹ ",
          hintText: label,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        ),
      ),
    );
  }

  Widget _buildFilterTag(String label, String value) {
    final active = priceRange == value;
    return GestureDetector(
      onTap: () => setState(() {
        priceRange = active ? '' : value;
        minPrice = ''; maxPrice = '';
      }),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: active ? Colors.orange : Colors.white,
          border: Border.all(color: active ? Colors.orange : Colors.grey.shade200),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(label, style: TextStyle(fontSize: 12, color: active ? Colors.white : Colors.black)),
      ),
    );
  }
}
