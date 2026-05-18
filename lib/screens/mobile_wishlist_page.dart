import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../context/wishlist_context.dart';
import '../context/cart_context.dart';
import '../context/auth_context.dart';
import '../utils/image_utils.dart';
import 'package:fluttertoast/fluttertoast.dart';
import '../widgets/mobile_bottom_nav.dart';

class MobileShoppingListPage extends StatefulWidget {
  static const String routeName = '/account/shopping-list';

  const MobileShoppingListPage({super.key});

  @override
  State<MobileShoppingListPage> createState() => _MobileShoppingListPageState();
}

class _MobileShoppingListPageState extends State<MobileShoppingListPage> {
  String? activeGroupKey;
  bool isRenameModalOpen = false;
  bool isDeleteConfirmOpen = false;
  bool showResetModal = false;
  dynamic pendingAdd;
  String renameValue = "";
  Map<String, dynamic>? activeGroupMenu;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<WishlistContext>().fetchWishlist();
      context.read<CartContext>().fetchCart();
    });
  }

  String getImageUrl(dynamic item) {
    if (item['image'] != null && item['image'] != "") return item['image'];
    if (item['photos'] != null && (item['photos'] as List).isNotEmpty) return item['photos'][0];
    return "https://via.placeholder.com/150";
  }

  String formatPrice(dynamic price, String currency) {
    final amount = double.tryParse(price.toString()) ?? 0.0;
    final symbol = currency == "USD" ? "\$" : "₹";
    return "$symbol${amount % 1 == 0 ? amount.toInt() : amount.toStringAsFixed(2)}";
  }

  String getCurrency(dynamic item) {
    final country = (item['country'] ?? item['restaurantCountry'] ?? "India").toString().toLowerCase();
    return ["us", "usa", "united states"].contains(country) ? "USD" : "INR";
  }

  void handleAddToCart(dynamic item, {bool skipCheck = false}) async {
    final auth = context.read<AuthContext>();
    final cartCtx = context.read<CartContext>();

    if (!auth.isAuthenticated) {
      Navigator.pushNamed(context, '/login');
      return;
    }

    if (item['hasVariants'] == true) {
      Navigator.pushNamed(context, '/product/${item['_id']}');
      return;
    }

    final businessId = item['businessId'] ?? item['restaurantId'];
    final existingStoreId = cartCtx.restaurantId;

    if (!skipCheck && existingStoreId != null && existingStoreId != businessId.toString()) {
      setState(() {
        pendingAdd = item;
        showResetModal = true;
      });
      return;
    }

    final cartItem = {
      "itemId": item['_id'],
      "name": item['name'],
      "quantity": 1,
      "totalPrice": double.tryParse((item['salePrice'] ?? item['totalPrice'] ?? item['price']).toString()) ?? 0.0,
      "unitPrice": double.tryParse((item['salePrice'] ?? item['totalPrice'] ?? item['price']).toString()) ?? 0.0,
      "photos": item['photos'] ?? (item['image'] != null ? [item['image']] : []),
      "currency": getCurrency(item),
    };

    final res = await cartCtx.addToCart(
      restaurantId: businessId.toString(),
      restaurantName: item['businessName'] ?? item['restaurantName'] ?? "Store",
      items: [cartItem],
      serviceType: item['serviceType'] ?? "delivery",
      paymentModes: item['paymentModesAccepted'] ?? [],
      businessType: item['businessType'] ?? "grocery",
      pincode: item['pinCode'] ?? "",
      country: item['country'] ?? "India",
      itemDetails: item,
    );

    if (res['success'] == true) {
      Fluttertoast.showToast(msg: "Added to cart!");
    } else {
      Fluttertoast.showToast(msg: res['message'] ?? "Failed to add to cart");
    }
  }

  @override
  Widget build(BuildContext context) {
    final wishlistCtx = context.watch<WishlistContext>();
    final cartCtx = context.watch<CartContext>();

    if (wishlistCtx.isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: Color(0xFF0B7CFF))),
      );
    }

    final selectedGroup = wishlistCtx.wishlistGroups.cast<Map<String, dynamic>>().firstWhere(
      (g) => g['key'] == activeGroupKey,
      orElse: () => <String, dynamic>{},
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F5),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft, color: Color(0xFF64748B), size: 20),
          onPressed: () {
            if (activeGroupKey != null) {
              setState(() => activeGroupKey = null);
            } else if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else {
              Navigator.pushReplacementNamed(context, '/');
            }
          },
        ),
        title: Text(
          activeGroupKey != null ? (selectedGroup['label'] ?? "") : "Shopping List",
          style: const TextStyle(color: Colors.black, fontSize: 16, fontWeight: FontWeight.w600),
        ),
        actions: [
          if (activeGroupKey == null)
            IconButton(
              icon: const Icon(LucideIcons.plus, color: Colors.black, size: 24),
              onPressed: () => wishlistCtx.setIsCreateWishlistModalOpen(true),
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: const Color(0xFFE2E8F0), height: 1),
        ),
      ),
      bottomNavigationBar: const MobileBottomNav(),
      body: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;
          if (activeGroupKey != null) {
            setState(() => activeGroupKey = null);
          } else if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          } else {
            Navigator.pushReplacementNamed(context, '/');
          }
        },
        child: Stack(
          children: [
          if (wishlistCtx.items.isEmpty)
            _buildEmptyState()
          else if (activeGroupKey == null)
            _buildGroupsView(wishlistCtx)
          else
            _buildItemsView(selectedGroup, cartCtx),
          
          if (showResetModal) _buildResetModal(),
          if (wishlistCtx.isCreateWishlistModalOpen) _buildCreateModal(wishlistCtx),
          if (isRenameModalOpen) _buildRenameModal(wishlistCtx),
          if (isDeleteConfirmOpen) _buildDeleteModal(wishlistCtx),
          if (activeGroupMenu != null && !isRenameModalOpen && !isDeleteConfirmOpen) _buildOptionsMenu(wishlistCtx),
        ],
      ),
    ),
  );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(color: Color(0xFFF1F5F9), shape: BoxShape.circle),
            child: const Icon(LucideIcons.shoppingBag, color: Color(0xFF94A3B8), size: 36),
          ),
          const SizedBox(height: 20),
          const Text("Your shopping list is empty", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 40),
            child: Text(
              "Save products you like and they will show up here for quick access later.",
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF64748B), fontSize: 14),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => Navigator.pushNamed(context, '/'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0B7CFF),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: const Text("Explore Products", style: TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }

  Widget _buildGroupsView(WishlistContext ctx) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: ctx.wishlistGroups.length,
      itemBuilder: (context, index) {
        final group = ctx.wishlistGroups[index];
        final items = group['items'] as List;
        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: items.isNotEmpty 
                  ? ImageUtils.buildImage(getImageUrl(items[0]), width: 80, height: 80, fit: BoxFit.cover)
                  : Container(width: 80, height: 80, color: const Color(0xFFECECEC)),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(group['label'], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(
                      "${items.length} item${items.length == 1 ? '' : 's'}",
                      style: const TextStyle(color: Color(0xFF0B7CFF), fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => setState(() => activeGroupKey = group['key']),
                child: const Text("See All", style: TextStyle(color: Colors.black, fontWeight: FontWeight.w600)),
              ),
              IconButton(
                icon: const Icon(LucideIcons.moreVertical, color: Color(0xFF94A3B8), size: 20),
                onPressed: () => setState(() => activeGroupMenu = group),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildItemsView(Map<String, dynamic> group, CartContext cartCtx) {
    final items = group['items'] as List? ?? [];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Text(group['label'] ?? "", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(width: 8),
              Text("${items.length} Items", style: const TextStyle(color: Color(0xFF4A90FF), fontWeight: FontWeight.w600)),
              const Spacer(),
              TextButton(
                onPressed: () => setState(() => activeGroupKey = null),
                child: const Text("See All", style: TextStyle(color: Colors.black, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 12,
              mainAxisSpacing: 20,
              childAspectRatio: 0.65,
            ),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              return _buildProductCard(item, cartCtx);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildProductCard(dynamic item, CartContext cartCtx) {
    final productId = item['_id'].toString();
    final isInCart = cartCtx.isInCart(productId);
    final quantity = cartCtx.getItemQuantity(productId);
    final currency = getCurrency(item);
    final price = double.tryParse((item['salePrice'] ?? item['totalPrice'] ?? item['price']).toString()) ?? 0.0;
    final originalPrice = double.tryParse((item['totalPrice'] ?? item['mrp'] ?? item['price']).toString()) ?? price;
    final discountPercent = originalPrice > price ? (((originalPrice - price) / originalPrice) * 100).round() : 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Stack(
          children: [
            GestureDetector(
              onTap: () => Navigator.pushNamed(context, '/product/$productId'),
              child: Container(
                height: 120,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(child: ImageUtils.buildImage(getImageUrl(item), fit: BoxFit.contain)),
              ),
            ),
            if (discountPercent > 0)
              Positioned(
                top: 0,
                left: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  decoration: const BoxDecoration(
                    color: Color(0xFF2F7A48),
                    borderRadius: BorderRadius.only(topLeft: Radius.circular(12), bottomRight: Radius.circular(8)),
                  ),
                  child: Text("$discountPercent% OFF", style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
                ),
              ),
            Positioned(
              top: 8,
              right: 8,
              child: GestureDetector(
                onTap: () {}, // Wishlist sheet
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4)]),
                  child: const Icon(LucideIcons.bookmark, size: 14, color: Color(0xFFCBD5E1)),
                ),
              ),
            ),
            Positioned(
              bottom: 8,
              right: 8,
              child: isInCart 
                ? _buildQuantityCounter(item, cartCtx, quantity)
                : _buildAddButton(item),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          item['name'],
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, height: 1.2),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Text(formatPrice(price, currency), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            if (originalPrice > price) ...[
              const SizedBox(width: 4),
              Text(formatPrice(originalPrice, currency), style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8), decoration: TextDecoration.lineThrough)),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildQuantityCounter(dynamic item, CartContext cartCtx, int quantity) {
    final cartItemId = cartCtx.getCartItemId(item['_id'].toString());
    return Container(
      height: 32,
      width: 80,
      decoration: BoxDecoration(color: const Color(0xFF0B7CFF), borderRadius: BorderRadius.circular(9)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          IconButton(
            padding: EdgeInsets.zero,
            icon: Icon(quantity == 1 ? LucideIcons.trash2 : LucideIcons.minus, color: Colors.white, size: 14),
            onPressed: () {
              if (cartItemId != null) {
                if (quantity == 1) {
                  cartCtx.removeCartItem(cartItemId);
                } else {
                  cartCtx.updateCartItem(cartItemId, quantity - 1);
                }
              }
            },
          ),
          Text("$quantity", style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
          IconButton(
            padding: EdgeInsets.zero,
            icon: const Icon(LucideIcons.plus, color: Colors.white, size: 14),
            onPressed: () {
              if (cartItemId != null) cartCtx.updateCartItem(cartItemId, quantity + 1);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAddButton(dynamic item) {
    return GestureDetector(
      onTap: () => handleAddToCart(item),
      child: Container(
        height: 32,
        width: 32,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: const Color(0xFF0B7CFF), width: 1.5),
        ),
        child: const Icon(LucideIcons.plus, color: Color(0xFF0B7CFF), size: 15),
      ),
    );
  }

  Widget _buildResetModal() {
    return _buildOverlay(
      child: Container(
        width: 340,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(28)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Items already in cart", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            const Text(
              "Your cart has items from another store. Reset the cart to add this wishlist item?",
              style: TextStyle(color: Color(0xFF64748B), fontSize: 14, height: 1.5),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => setState(() => showResetModal = false),
                    style: OutlinedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    child: const Text("Cancel", style: TextStyle(color: Color(0xFF334155))),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      await context.read<CartContext>().clearCart();
                      handleAddToCart(pendingAdd, skipCheck: true);
                      setState(() => showResetModal = false);
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0B7CFF), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    child: const Text("Reset Cart"),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCreateModal(WishlistContext ctx) {
    return _buildOverlay(
      child: Container(
        width: 340,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(28)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Create Wishlist", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            TextField(
              autofocus: true,
              onChanged: (v) => renameValue = v,
              decoration: InputDecoration(
                hintText: "Enter wishlist name",
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => ctx.setIsCreateWishlistModalOpen(false),
                    child: const Text("Cancel"),
                  ),
                ),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      // Logic to create wishlist with dummy product or empty
                      // In React it seems to just open a sheet to pick group
                      ctx.setIsCreateWishlistModalOpen(false);
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0B7CFF), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    child: const Text("Create"),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRenameModal(WishlistContext ctx) {
    return _buildOverlay(
      child: Container(
        width: 340,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(28)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Rename Wishlist", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            TextField(
              autofocus: true,
              controller: TextEditingController(text: renameValue)..selection = TextSelection.collapsed(offset: renameValue.length),
              onChanged: (v) => renameValue = v,
              decoration: InputDecoration(
                hintText: "Enter wishlist name",
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => setState(() => isRenameModalOpen = false),
                    child: const Text("Cancel"),
                  ),
                ),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      final items = (activeGroupMenu!['items'] as List).map((e) => e['_id'].toString()).toList();
                      await ctx.renameWishlistGroup(activeGroupMenu!['label'], renameValue, items);
                      setState(() {
                        isRenameModalOpen = false;
                        activeGroupMenu = null;
                        if (activeGroupKey == activeGroupMenu?['key']) activeGroupKey = renameValue.toLowerCase().replaceAll(' ', '_');
                      });
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0B7CFF), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    child: const Text("Save"),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDeleteModal(WishlistContext ctx) {
    return _buildOverlay(
      child: Container(
        width: 340,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(28)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Delete Wishlist", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            const Text("Are you sure you want to delete this wishlist?", textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF64748B))),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => setState(() => isDeleteConfirmOpen = false),
                    child: const Text("Cancel"),
                  ),
                ),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      final items = (activeGroupMenu!['items'] as List).map((e) => e['_id'].toString()).toList();
                      await ctx.deleteWishlistGroup(activeGroupMenu!['label'], items);
                      setState(() {
                        isDeleteConfirmOpen = false;
                        activeGroupMenu = null;
                        if (activeGroupKey == activeGroupMenu?['key']) activeGroupKey = null;
                      });
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.red, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    child: const Text("Delete"),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionsMenu(WishlistContext ctx) {
    return Positioned(
      bottom: 74,
      left: 16,
      right: 16,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.16), blurRadius: 30, offset: const Offset(0, -10))],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 6, decoration: BoxDecoration(color: const Color(0xFFCBD5E1), borderRadius: BorderRadius.circular(3))),
            const SizedBox(height: 16),
            _buildOptionItem(LucideIcons.edit3, "Rename Wishlist", const Color(0xFFF1F5F9), const Color(0xFF64748B), () {
              setState(() {
                renameValue = activeGroupMenu!['label'];
                isRenameModalOpen = true;
              });
            }),
            const SizedBox(height: 8),
            _buildOptionItem(LucideIcons.trash2, "Delete Wishlist", const Color(0xFFFEF2F2), Colors.red, () {
              setState(() => isDeleteConfirmOpen = true);
            }),
            const SizedBox(height: 8),
            _buildOptionItem(LucideIcons.x, "Cancel", const Color(0xFFF1F5F9), const Color(0xFF64748B), () {
              setState(() => activeGroupMenu = null);
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionItem(IconData icon, String label, Color bg, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 12),
            Text(label, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: label == "Delete Wishlist" ? Colors.red : Colors.black)),
          ],
        ),
      ),
    );
  }

  Widget _buildOverlay({required Widget child}) {
    return Positioned.fill(
      child: Container(
        color: Colors.black54,
        child: Center(child: child),
      ),
    );
  }
}
