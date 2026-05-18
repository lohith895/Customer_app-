import 'package:flutter/material.dart';
import '../utils/image_utils.dart';
import 'package:provider/provider.dart';

import '../context/cart_context.dart';
import '../context/auth_context.dart';
import '../widgets/mobile_navbar.dart';

class Toast {
  static void error(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), backgroundColor: Colors.red));
  }
  static void success(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), backgroundColor: Colors.green));
  }
}

class ProductsSidebar extends StatelessWidget {
  final dynamic sidebarData, type, category, subcategory, expandedBusinessType, expandedCategory;
  final dynamic toggleBusinessTypeExpand, toggleCategoryExpand, goToBusinessType, goToMainCategory, goToSubcategory;
  final dynamic priceRange, setPriceRange, selectedDiscount, setSelectedDiscount, resetFilters;
  final dynamic hasActiveFilters, activeFilterCount, categorySearchQuery, setCategorySearchQuery;
  final dynamic categoriesLoading, handleRefreshCategories, getFilteredMainCategories, getSubcategories, showCategories;

  const ProductsSidebar({
    super.key,
    this.sidebarData, this.type, this.category, this.subcategory, this.expandedBusinessType, this.expandedCategory,
    this.toggleBusinessTypeExpand, this.toggleCategoryExpand, this.goToBusinessType, this.goToMainCategory, this.goToSubcategory,
    this.priceRange, this.setPriceRange, this.selectedDiscount, this.setSelectedDiscount, this.resetFilters,
    this.hasActiveFilters, this.activeFilterCount, this.categorySearchQuery, this.setCategorySearchQuery,
    this.categoriesLoading, this.handleRefreshCategories, this.getFilteredMainCategories, this.getSubcategories, this.showCategories,
  });

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

// -------------------------------------------------------------
// Helper Functions
// -------------------------------------------------------------

String resolveItemId(dynamic item) {
  if (item is Map) return (item['_id'] ?? item['id'] ?? '').toString();
  try { return item.id?.toString() ?? item.sId?.toString() ?? ''; } catch (_) { return ''; }
}



// -------------------------------------------------------------
// SearchProductCard
// -------------------------------------------------------------

class SearchProductCard extends StatelessWidget {
  final dynamic item;
  final int quantity;
  final bool isUpdating;
  final VoidCallback onOpen;
  final VoidCallback onAdd;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final bool isInWishlist;
  final VoidCallback onToggleWishlist;


  const SearchProductCard({
    super.key,
    required this.item,
    required this.quantity,
    required this.isUpdating,
    required this.onOpen,
    required this.onAdd,
    required this.onIncrement,
    required this.onDecrement,
    required this.isInWishlist,
    required this.onToggleWishlist,
  });

  @override
  Widget build(BuildContext context) {
    // Resolve numbers mapped from Map or arbitrary structures
    final double totalPriceStr = double.tryParse(item['totalPrice']?.toString() ?? '0') ?? 0.0;
    final double priceStr = double.tryParse(item['price']?.toString() ?? item['salePrice']?.toString() ?? item['mrp']?.toString() ?? '0') ?? 0.0;
    final double price = totalPriceStr > 0 ? totalPriceStr : priceStr;
    
    final double originalPrice = double.tryParse(item['originalPrice']?.toString() ?? item['mrp']?.toString() ?? '0') ?? 0.0;
    final int discount = (double.tryParse(item['discountPercentage']?.toString() ?? '0') ?? 0.0).round();

    final String name = item['name']?.toString() ?? '';
    final String storeName = item['businessName']?.toString() ?? item['restaurantName']?.toString() ?? item['storeName']?.toString() ?? '';

    final imageUrl = ImageUtils.extractImageUrl(item);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: onOpen,
            child: Container(
              height: 118,
              decoration: BoxDecoration(
                color: const Color(0xFFF6F7FB),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Stack(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: Center(
                      child: ImageUtils.buildImage(
                        imageUrl,
                        fit: BoxFit.contain,
                        errorWidget: ImageUtils.buildImage(null, fit: BoxFit.contain),
                      ),
                    ),
                  ),

                  if (discount > 0)
                    Positioned(
                      left: 0,
                      top: 0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: const BoxDecoration(
                          color: Color(0xFF047857), // emerald-700
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(18),
                            bottomRight: Radius.circular(12),
                          ),
                        ),
                        child: Text(
                          '$discount% OFF',
                          style: const TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: Colors.white, height: 1),
                        ),
                      ),
                    ),

                  Positioned(
                    right: 8,
                    top: 8,
                    child: GestureDetector(
                      onTap: () {
                        // Prevent bubbling is handled by GestureDetector
                        onToggleWishlist();
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 28, height: 28,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isInWishlist ? const Color(0xFFF43F5E) : Colors.white.withValues(alpha: 0.9), // rose-500
                          boxShadow: isInWishlist ? [] : const [BoxShadow(color: Color(0x0a000000), blurRadius: 4, offset: Offset(0, 1))],
                        ),
                        child: Icon(
                          isInWishlist ? Icons.favorite : Icons.favorite_border,
                          size: 14,
                          color: isInWishlist ? Colors.white : const Color(0xFF9CA3AF),
                        ),
                      ),
                    ),
                  ),

                  Positioned(
                    bottom: 8,
                    right: 8,
                    child: quantity > 0
                        ? Container(
                            height: 32,
                            decoration: BoxDecoration(
                              color: const Color(0xFF1976F3),
                              borderRadius: BorderRadius.circular(8),
                              boxShadow: const [BoxShadow(color: Color(0x381976F3), blurRadius: 14, offset: Offset(0, 6))],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                GestureDetector(
                                  onTap: isUpdating ? null : onDecrement,
                                  child: Opacity(
                                    opacity: isUpdating ? 0.5 : 1.0,
                                    child: const SizedBox(
                                      width: 32, height: 32,
                                      child: Icon(Icons.remove, size: 14, color: Colors.white),
                                    ),
                                  ),
                                ),
                                Container(
                                  constraints: const BoxConstraints(minWidth: 16),
                                  alignment: Alignment.center,
                                  child: Text('$quantity', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white)),
                                ),
                                GestureDetector(
                                  onTap: isUpdating ? null : onIncrement,
                                  child: Opacity(
                                    opacity: isUpdating ? 0.5 : 1.0,
                                    child: const SizedBox(
                                      width: 32, height: 32,
                                      child: Icon(Icons.add, size: 14, color: Colors.white),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                        : GestureDetector(
                            onTap: isUpdating ? null : onAdd,
                            child: Opacity(
                              opacity: isUpdating ? 0.5 : 1.0,
                              child: Container(
                                width: 32, height: 32,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: const Color(0xFF1976F3), width: 2),
                                ),
                                child: const Icon(Icons.add, size: 16, color: Color(0xFF1976F3)),
                              ),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
          
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 8, 2, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: onOpen,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 32),
                    child: Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, height: 1.3, color: Color(0xFF0F172A)),
                    ),
                  ),
                ),
                
                const SizedBox(height: 8),
                
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Rs.$price',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, height: 1.0, color: Color(0xFF0F172A)),
                    ),
                    if (originalPrice > price) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Rs.$originalPrice',
                        style: const TextStyle(fontSize: 9, height: 1.0, color: Color(0xFF94A3B8), decoration: TextDecoration.lineThrough),
                      ),
                    ],
                  ],
                ),

                if (storeName.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.store, size: 10, color: Color(0xFF94A3B8)),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          storeName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 9, color: Color(0xFF94A3B8)),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// -------------------------------------------------------------
// MobileSearchResultsProducts (Main Widget)
// -------------------------------------------------------------

class MobileSearchResultsProducts extends StatefulWidget {
  final List<dynamic>? items;
  final String searchQuery;
  final bool shouldShowSkeleton;
  final int totalItemsCount;

  final bool Function(String) isInWishlist;
  final VoidCallback toggleWishlist; // Note: In React, toggleWishlist passes (wishlistProduct).
  final Function(dynamic) toggleWishlistWithProduct; 
  final dynamic Function(dynamic) toWishlistProduct;
  
  // Sidebar props
  final dynamic sidebarData, type, category, subcategory, expandedBusinessType, expandedCategory;
  final dynamic toggleBusinessTypeExpand, toggleCategoryExpand, goToBusinessType, goToMainCategory, goToSubcategory;
  final dynamic priceRange, setPriceRange, selectedDiscount, setSelectedDiscount, resetFilters;
  final bool hasActiveFilters;
  final int activeFilterCount;
  final dynamic categorySearchQuery, setCategorySearchQuery;
  final dynamic categoriesLoading, handleRefreshCategories, getFilteredMainCategories, getSubcategories;

  const MobileSearchResultsProducts({
    super.key,
    this.items,
    this.searchQuery = "",
    this.shouldShowSkeleton = false,
    this.totalItemsCount = 0,
    required this.isInWishlist,
    required this.toggleWishlist,
    required this.toggleWishlistWithProduct,
    required this.toWishlistProduct,
    
    this.sidebarData, this.type, this.category, this.subcategory, this.expandedBusinessType, this.expandedCategory,
    this.toggleBusinessTypeExpand, this.toggleCategoryExpand, this.goToBusinessType, this.goToMainCategory, this.goToSubcategory,
    this.priceRange, this.setPriceRange, this.selectedDiscount, this.setSelectedDiscount, this.resetFilters,
    this.hasActiveFilters = false, this.activeFilterCount = 0, this.categorySearchQuery, this.setCategorySearchQuery,
    this.categoriesLoading, this.handleRefreshCategories, this.getFilteredMainCategories, this.getSubcategories,
  });

  @override
  State<MobileSearchResultsProducts> createState() => _MobileSearchResultsProductsState();
}

class _MobileSearchResultsProductsState extends State<MobileSearchResultsProducts> {
  Map<String, bool> updatingQuantity = {};
  bool mobileFilterOpen = false;

  Future<void> _handleAddToCart(dynamic item, AuthContext authContext, CartContext cartContext) async {
    if (authContext.user == null) {
      Navigator.pushNamed(context, "/login");
      return;
    }
    if (item == null) return;

    final resolvedItemId = resolveItemId(item);
    setState(() => updatingQuantity[resolvedItemId] = true);

    try {
      final restaurantId = (item['businessId'] ?? item['restaurantId'] ?? item['supplierId'] ?? '').toString();
      final restaurantName = (item['businessName'] ?? item['restaurantName'] ?? item['supplierName'] ?? "Store").toString();

      final result = await cartContext.addToCart(
        productId: resolvedItemId,
        restaurantId: restaurantId,
        restaurantName: restaurantName,
        serviceType: item['serviceType']?.toString(),
        itemDetails: item,
      );

      if (!mounted) return;
      if (result['success'] != true) {
        Toast.error(context, result['message'] ?? "Failed to add to cart");
      } else {
        Toast.success(context, "Added to cart!");
      }
    } catch (_) {
      if (mounted) Toast.error(context, "Failed to add to cart");
    } finally {
      if (mounted) setState(() => updatingQuantity[resolvedItemId] = false);
    }
  }

  Future<void> _handleIncrement(dynamic item, AuthContext authContext, CartContext cartContext) async {
    if (authContext.user == null) {
      Navigator.pushNamed(context, "/login");
      return;
    }

    final resolvedItemId = resolveItemId(item);
    final isInCart = cartContext.isInCart(resolvedItemId);
    
    setState(() => updatingQuantity[resolvedItemId] = true);
    try {
      if (isInCart) {
        await cartContext.incrementItem(resolvedItemId);
      } else {
        await _handleAddToCart(item, authContext, cartContext);
      }
    } finally {
      if (mounted) setState(() => updatingQuantity[resolvedItemId] = false);
    }
  }

  Future<void> _handleDecrement(dynamic item, AuthContext authContext, CartContext cartContext) async {
    if (authContext.user == null) {
      Navigator.pushNamed(context, "/login");
      return;
    }

    final resolvedItemId = resolveItemId(item);
    setState(() => updatingQuantity[resolvedItemId] = true);
    try {
      await cartContext.decrementItem(resolvedItemId);
    } finally {
      if (mounted) setState(() => updatingQuantity[resolvedItemId] = false);
    }
  }

  void _handleClear() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      return;
    }
    Navigator.of(context).pushReplacementNamed('/');
  }

  @override
  Widget build(BuildContext context) {
    CartContext cartContext;
    try { cartContext = Provider.of<CartContext>(context); } catch(_) { cartContext = CartContext(); }
    
    AuthContext authContext;
    try { authContext = Provider.of<AuthContext>(context); } catch(_) { authContext = AuthContext(); }

    final resultItems = widget.items ?? [];

    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB), // gray-50
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: MobileNavbar(
                  filterSlot: GestureDetector(
                    onTap: () => setState(() => mobileFilterOpen = true),
                    child: Container(
                      width: 40, height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE5E7EB)), // gray-200
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          const Icon(Icons.tune, size: 18, color: Color(0xFF374151)), // gray-700
                          if (widget.hasActiveFilters)
                            Positioned(
                              right: -4, top: -4,
                              child: Container(
                                constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
                                padding: const EdgeInsets.symmetric(horizontal: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEA580C), // orange-600
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  '${widget.activeFilterCount}',
                                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Spacer for navbar offset
              const SliverToBoxAdapter(child: SizedBox(height: 60)), // transition height simulated

              SliverToBoxAdapter(
                child: Container(height: 8, width: double.infinity, color: const Color(0xFFF8FAFC)), // slate-50
              ),

              SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: const Color(0xFFE2E8F0)), // slate-200
                        boxShadow: const [BoxShadow(color: Color(0x0D0F172A), blurRadius: 24, offset: Offset(0, 8))],
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 40, height: 40,
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF7ED), // orange-50
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Icon(Icons.search, size: 18, color: Color(0xFFF97316)), // orange-500
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Search: "${widget.searchQuery}"',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${widget.totalItemsCount} products',
                                  style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                        boxShadow: const [BoxShadow(color: Color(0x0D0F172A), blurRadius: 2, offset: Offset(0, 1))], // shadow-sm roughly
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text('Showing search results', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF0F172A))),
                              Text('Mobile product cards only', style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8))),
                            ],
                          ),
                          GestureDetector(
                            onTap: _handleClear,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9), // slate-100
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Text('Clear', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF475569))),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    if (widget.shouldShowSkeleton)
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.65, // Adjust as needed
                        ),
                        itemCount: 8,
                        itemBuilder: (context, index) => Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              height: 118,
                              decoration: BoxDecoration(color: const Color(0xFFE2E8F0), borderRadius: BorderRadius.circular(18)),
                            ),
                            const SizedBox(height: 8),
                            Container(height: 12, width: MediaQuery.of(context).size.width * 0.3, decoration: BoxDecoration(color: const Color(0xFFE2E8F0), borderRadius: BorderRadius.circular(4))),
                            const SizedBox(height: 8),
                            Container(height: 12, width: MediaQuery.of(context).size.width * 0.2, decoration: BoxDecoration(color: const Color(0xFFE2E8F0), borderRadius: BorderRadius.circular(4))),
                          ],
                        ),
                      )
                    else if (resultItems.isEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Column(
                          children: const [
                            Text("No products found", style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF0F172A))),
                            SizedBox(height: 4),
                            Text("Try another search term.", style: TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                          ],
                        ),
                      )
                    else
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3, // grid-cols-3
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.55, 
                        ),
                        itemCount: resultItems.length,
                        itemBuilder: (context, index) {
                          final item = resultItems[index];
                          final resolvedItemId = resolveItemId(item);
                          final wishlistProduct = widget.toWishlistProduct(item);

                          return SearchProductCard(
                            item: item,
                            quantity: cartContext.getItemQuantity(resolvedItemId),
                            isUpdating: updatingQuantity[resolvedItemId] == true,
                            onOpen: () => Navigator.pushNamed(context, '/product/$resolvedItemId'),
                            onAdd: () => _handleAddToCart(item, authContext, cartContext),
                            onIncrement: () => _handleIncrement(item, authContext, cartContext),
                            onDecrement: () => _handleDecrement(item, authContext, cartContext),
                            isInWishlist: widget.isInWishlist(resolvedItemId),
                            onToggleWishlist: () => widget.toggleWishlistWithProduct(wishlistProduct),
                          );
                        },
                      ),

                    const SizedBox(height: 16),

                    if (resultItems.isNotEmpty && (resultItems[0]['businessName'] != null || resultItems[0]['restaurantName'] != null))
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Row(
                          children: const [
                            Icon(Icons.location_on, size: 14, color: Color(0xFF94A3B8)),
                            SizedBox(width: 8),
                            Expanded(child: Text("Tap a product card to open full details.", style: TextStyle(fontSize: 12, color: Color(0xFF64748B)))),
                          ],
                        ),
                      ),
                  ]),
                ),
              ),
            ],
          ),

          if (mobileFilterOpen)
            Stack(
              children: [
                GestureDetector(
                  onTap: () => setState(() => mobileFilterOpen = false),
                  child: Container(color: Colors.black.withValues(alpha: 0.6)), // black/60
                ),
                Positioned(
                  left: 0, right: 0, bottom: 0,
                  height: MediaQuery.of(context).size.height * 0.85,
                  child: Container(
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.only(topLeft: Radius.circular(24), topRight: Radius.circular(24)),
                    ),
                    child: Column(
                      children: [
                        // Header
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFF3F4F6)))), // border-gray-100
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text("Filters", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                              GestureDetector(
                                onTap: () => setState(() => mobileFilterOpen = false),
                                child: Container(
                                  width: 40, height: 40,
                                  decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFFF3F4F6)), // bg-gray-100
                                  child: const Icon(Icons.close, size: 20, color: Color(0xFF4B5563)), // text-gray-600
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Content
                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                            child: ProductsSidebar(
                              sidebarData: widget.sidebarData,
                              type: widget.type,
                              category: widget.category,
                              subcategory: widget.subcategory,
                              expandedBusinessType: widget.expandedBusinessType,
                              expandedCategory: widget.expandedCategory,
                              toggleBusinessTypeExpand: widget.toggleBusinessTypeExpand,
                              toggleCategoryExpand: widget.toggleCategoryExpand,
                              goToBusinessType: widget.goToBusinessType,
                              goToMainCategory: widget.goToMainCategory,
                              goToSubcategory: widget.goToSubcategory,
                              priceRange: widget.priceRange,
                              setPriceRange: widget.setPriceRange,
                              selectedDiscount: widget.selectedDiscount,
                              setSelectedDiscount: widget.setSelectedDiscount,
                              resetFilters: widget.resetFilters,
                              hasActiveFilters: widget.hasActiveFilters,
                              activeFilterCount: widget.activeFilterCount,
                              categorySearchQuery: widget.categorySearchQuery,
                              setCategorySearchQuery: widget.setCategorySearchQuery,
                              categoriesLoading: widget.categoriesLoading,
                              handleRefreshCategories: widget.handleRefreshCategories,
                              getFilteredMainCategories: widget.getFilteredMainCategories,
                              getSubcategories: widget.getSubcategories,
                              showCategories: false,
                            ),
                          ),
                        ),
                        // Footer
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            border: Border(top: BorderSide(color: Color(0xFFF3F4F6))),
                          ),
                          child: Row(
                            children: [
                              if (widget.hasActiveFilters && widget.resetFilters != null) ...[
                                Expanded(
                                  child: GestureDetector(
                                    onTap: widget.resetFilters,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(vertical: 14),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFEF2F2), // red-50
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: const [
                                          Icon(Icons.refresh, size: 18, color: Color(0xFFDC2626)), // red-600
                                          SizedBox(width: 8),
                                          Text("Clear Filters", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFFDC2626))),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                              ],
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => setState(() => mobileFilterOpen = false),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(vertical: 14),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEA580C), // orange-600
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    alignment: Alignment.center,
                                    child: const Text("Show Products", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
