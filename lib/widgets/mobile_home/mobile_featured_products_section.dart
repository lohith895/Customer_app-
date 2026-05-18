import 'package:flutter/material.dart';
import '../../utils/image_utils.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';
import 'dart:async';

import '../../api/api.dart';
import '../../context/cart_context.dart';
import '../../context/auth_context.dart';
import '../../context/wishlist_context.dart';
import '../../utils/checkout_utils.dart';
import '../modals/cart_conflict_modal.dart';
import '../modals/store_closed_modal.dart';

class MobileFeaturedProductsSection extends StatefulWidget {
  const MobileFeaturedProductsSection({super.key});

  @override
  State<MobileFeaturedProductsSection> createState() => _MobileFeaturedProductsSectionState();
}

class _MobileFeaturedProductsSectionState extends State<MobileFeaturedProductsSection> {
  final ScrollController _scrollController = ScrollController();
  
  // Data & Cache
  final Map<String, List<dynamic>> _cache = {};
  List<dynamic> _items = [];
  String? _activeCategory;
  bool _loading = true;
  bool _prefetchDone = false;

  // Modals Data
  bool _isResettingCart = false;

  final List<Map<String, dynamic>> _categories = [
    {"label": "All", "value": null},
    {"label": "Food", "value": "restaurant"},
    {"label": "Grocery", "value": "grocery"},
    {"label": "Medicines", "value": "pharmacy"},
  ];

  @override
  void initState() {
    super.initState();
    _loadAndPrefetch();
  }

  Future<void> _loadAndPrefetch() async {
    // 1. Load active category immediately
    await _fetchForCategory(_activeCategory);

    // 2. Prefetch others after a delay
    if (!_prefetchDone) {
      _prefetchDone = true;
      Future.delayed(const Duration(milliseconds: 800), () async {
        final remaining = ["restaurant", "grocery", "pharmacy"].where((c) => !_cache.containsKey(c));
        for (final c in remaining) {
          if (!mounted) break;
          await _fetchForCategory(c, silent: true);
          await Future.delayed(const Duration(milliseconds: 200));
        }
      });
    }
  }

  Future<void> _fetchForCategory(String? category, {bool silent = false}) async {
    if (_cache.containsKey(category ?? "all")) {
      if (!silent) {
        setState(() {
          _items = _cache[category ?? "all"]!;
          _loading = false;
        });
      }
      return;
    }

    if (!silent) setState(() => _loading = true);

    try {
      final endpoint = category != null ? '/api/menu/public/by-business-type' : '/api/menu/public/all-products';
      final res = await Api.get('$endpoint?page=1&limit=15&skipCategories=true${category != null ? "&type=$category" : ""}');
      
      final List rawItems = (res is List) ? res : (res?['data']?['items'] ?? res?['data'] ?? []);
      
      final List<dynamic> enriched = rawItems.map((item) {
        final Map<String, dynamic> m = Map.of(item);
        m['businessType'] = m['businessType'] ?? m['type'] ?? CheckoutUtils.resolveBusinessType(m);
        return m;
      }).toList();

      _cache[category ?? "all"] = enriched;
      if (!silent && mounted) {
        setState(() {
          _items = enriched;
          _loading = false;
        });
      }
    } catch (e) {
      debugPrint("Fetch featured error: $e");
      if (!silent && mounted) setState(() => _loading = false);
    }
  }

  void _handleHorizontalScroll(String direction) {
    final offset = direction == 'left' ? -250.0 : 250.0;
    _scrollController.animateTo(
      _scrollController.offset + offset,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  Future<void> _handleAddToCart(Map<String, dynamic> item) async {
    final auth = Provider.of<AuthContext>(context, listen: false);
    if (auth.user == null) {
      Navigator.pushNamed(context, '/login');
      return;
    }

    final cart = Provider.of<CartContext>(context, listen: false);
    final businessId = item['businessId'] ?? item['restaurantId'] ?? item['supplierId'];
    final businessName = item['businessName'] ?? item['restaurantName'] ?? "Store";

    // 1. Conflict Check
    if (cart.carts.isNotEmpty && cart.carts[0]['restaurantId'] != businessId) {
      showDialog(
        context: context,
        builder: (c) => CartConflictModal(
          existingStoreName: cart.carts[0]['restaurantName'] ?? "Another Store",
          newStoreName: businessName,
          onReset: () async {
            setState(() => _isResettingCart = true);
            await cart.clearCart();
            await cart.addToCart(
              productId: item['_id'] ?? item['id'],
              restaurantId: businessId,
              restaurantName: businessName,
              itemDetails: item,
            );
            setState(() => _isResettingCart = false);
            if (mounted) Navigator.pop(context);
          },
          isResetting: _isResettingCart,
        ),
      );
      return;
    }

    // 2. Closed Store Check
    final open = CheckoutUtils.isStoreOpenByTime(item['operatingHours']);
    if (open == false) {
      showDialog(
        context: context,
        builder: (c) => StoreClosedModal(
          storeName: businessName,
          onConfirm: () => cart.addToCart(
            productId: item['_id'] ?? item['id'],
            restaurantId: businessId,
            restaurantName: businessName,
            itemDetails: item,
          ),
        ),
      );
      return;
    }

    // 3. Regular Add
    await cart.addToCart(
      productId: item['_id'] ?? item['id'],
      restaurantId: businessId,
      restaurantName: businessName,
      itemDetails: item,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildHeader(),
        if (_loading) _buildLoadingCarousel()
        else if (_items.isEmpty) _buildEmptyState()
        else _buildCarousel(),
        _buildViewAll(),
      ],
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text("Featured Products", style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Colors.orange)),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _categories.map((cat) {
                  final active = _activeCategory == cat['value'];
                  return GestureDetector(
                    onTap: () {
                      setState(() => _activeCategory = cat['value']);
                      _fetchForCategory(_activeCategory);
                    },
                    child: Container(
                      margin: const EdgeInsets.only(left: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: active ? Colors.orange : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(cat['label'], style: TextStyle(
                        fontSize: 10, fontWeight: FontWeight.bold,
                        color: active ? Colors.white : Colors.grey.shade600,
                      )),
                    ),
                  );
                }).toList(),
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildCarousel() {
    // We achieve the 2-row effect by splitting the items into two rows
    // and placing them in a horizontal scroll view.
    final int columnCount = (_items.length / 2).ceil();

    return Stack(
      children: [
        SizedBox(
          height: 355, // Height for 2 rows + spacing
          child: ListView.builder(
            controller: _scrollController,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: columnCount,
            itemBuilder: (context, index) {
              final int topIdx = index * 2;
              final int bottomIdx = index * 2 + 1;
              
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildCard(_items[topIdx]),
                  const SizedBox(height: 12),
                  if (bottomIdx < _items.length) _buildCard(_items[bottomIdx]) else const SizedBox(height: 160), // Placeholder if odd number
                ],
              );
            },
          ),
        ),
        // Scroll Arrows
        Positioned(left: 8, top: 0, bottom: 0, child: Center(child: _scrollArrow('left'))),
        Positioned(right: 8, top: 0, bottom: 0, child: Center(child: _scrollArrow('right'))),
      ],
    );
  }

  Widget _scrollArrow(String dir) {
    return GestureDetector(
      onTap: () => _handleHorizontalScroll(dir),
      child: Container(
        height: 36, width: 36,
        decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 4)]),
        child: Icon(dir == 'left' ? Icons.chevron_left : Icons.chevron_right, size: 20),
      ),
    );
  }

  Widget _buildCard(Map<String, dynamic> item) {
    final String id = (item['_id'] ?? item['id']).toString();
    final cart = Provider.of<CartContext>(context);
    final inCart = cart.isInCart(id);
    final wishlist = Provider.of<WishlistContext>(context);
    final isWish = wishlist.isInWishlist(id);
    
    final image = ImageUtils.extractImageUrl(item);
    final price = (item['salePrice'] ?? item['totalPrice'] ?? item['price'] ?? 0.0).toDouble();

    return Container(
      width: 115, height: 165, margin: const EdgeInsets.only(right: 12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.grey.shade200)),
      child: Column(
        children: [
          Expanded(child: Stack(children: [
            ClipRRect(borderRadius: const BorderRadius.vertical(top: Radius.circular(18)), child: ImageUtils.buildImage(image, fit: BoxFit.cover, width: double.infinity, height: double.infinity)),
            Positioned(top: 6, right: 6, child: GestureDetector(
              onTap: () => wishlist.toggleWishlist(id),
              child: CircleAvatar(radius: 12, backgroundColor: isWish ? Colors.red : Colors.white70, child: Icon(Icons.favorite, size: 12, color: isWish ? Colors.white : Colors.grey)),
            )),
            Positioned(bottom: 6, right: 6, child: inCart ? _buildCounter(cart, id) : GestureDetector(
              onTap: () => _handleAddToCart(item),
              child: Container(decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Colors.blue), borderRadius: BorderRadius.circular(8)), padding: const EdgeInsets.all(4), child: const Icon(Icons.add, size: 16, color: Colors.blue)),
            )),
          ])),
          Padding(
            padding: const EdgeInsets.all(6),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(item['name'] ?? "", style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
              Text(item['restaurantName'] ?? "", style: const TextStyle(fontSize: 8, color: Colors.grey), maxLines: 1),
              const SizedBox(height: 2),
              Text("₹${price.toStringAsFixed(0)}", style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900)),
            ]),
          )
        ],
      ),
    );
  }

  Widget _buildCounter(CartContext cart, String productId) {
    final cartItemId = cart.getCartItemId(productId);
    final qty = cart.getItemQuantity(productId);
    
    return Container(
      height: 28, decoration: BoxDecoration(color: Colors.blue, borderRadius: BorderRadius.circular(8)),
      child: Row(children: [
        GestureDetector(
          onTap: () {
            if (cartItemId != null) {
              if (qty > 1) {
                cart.updateQuantity(cartItemId, qty - 1);
              } else {
                cart.removeLineItem(cartItemId);
              }
            }
          }, 
          child: const SizedBox(width: 24, child: Center(child: Icon(Icons.remove, size: 12, color: Colors.white)))
        ),
        Text("$qty", style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
        GestureDetector(
          onTap: () {
            if (cartItemId != null) cart.updateQuantity(cartItemId, qty + 1);
          }, 
          child: const SizedBox(width: 24, child: Center(child: Icon(Icons.add, size: 12, color: Colors.white)))
        ),
      ]),
    );
  }

  Widget _buildLoadingCarousel() {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!, highlightColor: Colors.grey[100]!,
      child: Container(height: 340, padding: const EdgeInsets.all(16), child: Column(children: [
        Row(children: List.generate(4, (_) => Container(width: 115, height: 160, margin: const EdgeInsets.only(right: 12), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18))))),
        const SizedBox(height: 12),
        Row(children: List.generate(4, (_) => Container(width: 115, height: 160, margin: const EdgeInsets.only(right: 12), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18))))),
      ])),
    );
  }

  Widget _buildEmptyState() {
     return const Padding(padding: EdgeInsets.symmetric(vertical: 40), child: Center(child: Text("No featured products found.", style: TextStyle(fontSize: 12, color: Colors.grey))));
  }

  Widget _buildViewAll() {
    return Center(
      child: TextButton(
        onPressed: () => Navigator.pushNamed(context, '/collection', arguments: {"type": "featured", "category": _activeCategory}),
        child: const Row(mainAxisSize: MainAxisSize.min, children: [
          Text("View All Featured Products", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.orange)),
          Icon(Icons.chevron_right, size: 14, color: Colors.orange),
        ]),
      ),
    );
  }
}
