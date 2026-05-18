import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:share_plus/share_plus.dart';

import '../api/api.dart';
import '../context/cart_context.dart';
import '../context/wishlist_context.dart';
import '../context/auth_context.dart';
import '../utils/image_utils.dart';
import '../widgets/restaurant_selections.dart';
import '../widgets/mobile_bottom_nav.dart';

class MobileSingleProductPage extends StatefulWidget {
  final String? productId;
  const MobileSingleProductPage({super.key, this.productId});

  @override
  State<MobileSingleProductPage> createState() => _MobileSingleProductPageState();
}

class _MobileSingleProductPageState extends State<MobileSingleProductPage> {
  dynamic product;
  dynamic restaurant;
  bool loading = true;
  String error = "";
  int selectedImageIndex = 0;
  Map<String, String> selectedAttributes = {};
  int quantity = 1;
  double? selectedLooseQuantity;
  String buyMode = "STRP"; // For pharmacy
  String tablets = ""; // For pharmacy
  bool addingToCart = false;
  bool showProductDetails = true;
  String activeInfoTab = "details";
  List<dynamic> relatedProducts = [];
  final ScrollController _scrollController = ScrollController();
  bool showStickyProductBar = false;
  Map<String, List<dynamic>> restaurantSelections = {};

  @override
  void initState() {
    super.initState();
    debugPrint("MobileSingleProductPage initialized with ID: ${widget.productId}");
    _scrollController.addListener(_onScroll);
    _fetchProduct();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!mounted) return;
    if (_scrollController.offset > 320 && !showStickyProductBar) {
      setState(() => showStickyProductBar = true);
    } else if (_scrollController.offset <= 320 && showStickyProductBar) {
      setState(() => showStickyProductBar = false);
    }
  }

  Future<void> _fetchProduct() async {
    if (widget.productId == null) return;
    try {
      final res = await Api.get('/api/products/${widget.productId}');
      if (!mounted) return;
      if (res != null && res['success'] == true) {
        setState(() {
          product = res['data'];
          restaurant = res['business'];
          loading = false;
          _initializeState();
        });
        _fetchRelatedProducts();
      } else {
        setState(() {
          error = "Product not found";
          loading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = e.toString();
        loading = false;
      });
    }
  }

  void _initializeState() {
    if (product == null) return;
    
    // Initialize loose quantity
    try {
      if (product['loose'] == true) {
        final customOptions = product['details']?['grocery']?['customQuantityOptions'] ?? product['customQuantityOptions'];
        final options = (customOptions as List?)?.map((e) => (e as num).toDouble()).toList() ?? [100.0, 250.0, 500.0, 1000.0];
        selectedLooseQuantity = options.isNotEmpty ? options[0] : 100.0;
      }
    } catch (e) {
      debugPrint("Initialize loose quantity error: $e");
    }

    // Initialize pharmacy mode
    try {
      final unit = product['unit']?.toString().toUpperCase();
      if (unit == "STRP") {
        final sellUnit = product['details']?['pharmacy']?['sellUnit'] ?? product['sellUnit'];
        buyMode = (sellUnit as List?)?.contains("PCS") == true ? "PCS" : "STRP";
      }
    } catch (e) {
      debugPrint("Initialize pharmacy mode error: $e");
    }

    // Initialize variants
    try {
      if (product['hasVariants'] == true && product['variants'] != null) {
        final variants = product['variants'] as List?;
        if (variants != null && variants.isNotEmpty) {
          final first = (variants[0]['attributes'] as Map?) ?? {};
          first.forEach((key, value) {
            selectedAttributes[key.toString()] = value.toString();
          });
        }
      }
    } catch (e) {
      debugPrint("Initialize variants error: $e");
    }
  }

  Future<void> _fetchRelatedProducts() async {
    try {
      final type = Uri.encodeComponent(product['businessType']?.toString() ?? "");
      final category = Uri.encodeComponent(product['category']?.toString() ?? "");
      final res = await Api.get('/api/menu/public/by-business-type?type=$type&category=$category&limit=10');
      if (!mounted) return;
      if (res != null && (res['success'] == true || res['data'] != null)) {
        final data = res['data'];
        final items = (data is Map && data['items'] is List) ? (data['items'] as List) : (data is List ? data : []);
        setState(() {
          relatedProducts = items.where((item) => item is Map && item['_id'] != product['_id']).toList();
        });
      }
    } catch (e) {
      debugPrint("Fetch related products error: $e");
    }
  }

  double _computePrice() {
    if (product == null) return 0.0;
    
    // Variant Price
    if (product['hasVariants'] == true && product['variants'] != null) {
      final variants = product['variants'] as List?;
      if (variants != null) {
        final match = variants.firstWhere((v) {
          final attrs = v['attributes'] as Map?;
          if (attrs == null) return false;
          return selectedAttributes.entries.every((e) => attrs[e.key]?.toString() == e.value);
        }, orElse: () => null);
        if (match != null) {
          return double.tryParse((match['salePrice'] ?? match['price']).toString()) ?? 0.0;
        }
      }
    }

    // Regular Price
    double basePrice = double.tryParse((product['salePrice'] ?? product['totalPrice'] ?? product['price']).toString()) ?? 0.0;

    // Add customizations price
    double customizationPrice = 0.0;
    restaurantSelections.forEach((group, items) {
      for (var item in items) {
        customizationPrice += double.tryParse(item['price']?.toString() ?? "0") ?? 0.0;
      }
    });
    basePrice += customizationPrice;

    // Loose Price
    if (product['loose'] == true && selectedLooseQuantity != null) {
      return (basePrice * selectedLooseQuantity!) / 1000;
    }

    // Pharmacy Price
    if (product['unit']?.toString().toUpperCase() == "STRP" && buyMode == "PCS") {
      final tabletsPerStrip = double.tryParse(product['unitsPerStrip'].toString()) ?? 1.0;
      final tabletPrice = basePrice / tabletsPerStrip;
      final qty = double.tryParse(tablets) ?? 0.0;
      return tabletPrice * qty;
    }

    return basePrice;
  }

  String formatMoney(double amount) {
    final currency = product?['currency'] == "USD" ? "\$" : "₹";
    return "$currency${amount % 1 == 0 ? amount.toInt() : amount.toStringAsFixed(2)}";
  }
  String? _resolveId(dynamic val) {
    if (val == null) return null;
    if (val is String) return val == "[object Object]" ? null : val;
    if (val is Map) {
      return (val['_id'] ?? val['id'] ?? val['\$oid'])?.toString();
    }
    return val.toString();
  }

  Future<void> _handleAddToCart({bool buyNow = false}) async {
    final auth = context.read<AuthContext>();
    final cartCtx = context.read<CartContext>();

    if (!auth.isAuthenticated) {
      Navigator.pushNamed(context, '/login');
      return;
    }

    // Robust ID resolution early for store check
    String? rId = _resolveId(restaurant?['_id']) ?? 
                 _resolveId(product['businessId']) ?? 
                 _resolveId(product['restaurantId']);

    // ✅ Multi-store cart check
    if (cartCtx.carts.isNotEmpty) {
      final firstCart = cartCtx.carts[0];
      final firstStoreId = _resolveId(firstCart['restaurantId']);
      
      if (firstStoreId != null && rId != null && firstStoreId != rId) {
        final bool? reset = await _showResetCartDialog(
          context, 
          firstCart['restaurantName'] ?? "another store",
          restaurant?['name'] ?? product['businessName'] ?? "this store"
        );
        if (reset == true) {
          await cartCtx.clearCart();
        } else {
          return; // User opted to keep the existing cart
        }
      }
    }

    // Check if already in cart to prevent "double-adding"
    final String pId = _resolveId(product?['_id']) ?? "";
    final int existingQty = cartCtx.getItemQuantity(pId);
    
    if (existingQty > 0) {
      // If already in cart, the +/- buttons handle it. 
      // The Add button shouldn't add more if clicked again (e.g. before UI transition).
      return;
    }

    setState(() => addingToCart = true);

    final price = _computePrice();
    final cartItem = {
      "itemId": _resolveId(product?['_id']),
      "name": product['name'],
      "quantity": 1,
      "unitValue": product['loose'] == true ? selectedLooseQuantity : (buyMode == "PCS" ? double.tryParse(tablets) : 1),
      "totalPrice": price,
      "unitPrice": price,
      "photos": product['photos'] ?? (product['image'] != null ? [product['image']] : []),
      "currency": product['currency'] ?? "INR",
      "variantId": product['hasVariants'] == true ? _getVariantId() : null,
      "variantAttributes": product['hasVariants'] == true ? selectedAttributes : null,
      "customizations": product['businessType'] == "restaurant" ? restaurantSelections : null,
      if (product['businessType'] == "pharmacy") ...{
        "sellUnit": buyMode,
        "tabletsSold": buyMode == "PCS" ? double.tryParse(tablets) : null,
        "stripsUsed": buyMode == "STRP" ? quantity : null,
        "unitsPerStrip": product['unitsPerStrip'],
      },
    };

    final res = await cartCtx.addToCart(
      restaurantId: rId,
      restaurantName: restaurant?['name'] ?? product['businessName'] ?? product['restaurantName'] ?? "Store",
      items: [cartItem],
      serviceType: restaurant?['serviceType'] ?? "delivery",
      paymentModes: (restaurant?['paymentModesAccepted'] as List?)?.map((e) => e.toString()).toList() ?? [],
      businessType: product['businessType']?.toString() ?? "grocery",
      pincode: restaurant?['address']?['pinCode']?.toString() ?? "",
      country: product['country']?.toString() ?? "India",
      itemDetails: product,
    );

    if (mounted) setState(() => addingToCart = false);

    if (res['success'] == true) {
      if (buyNow) {
        if (mounted) Navigator.pushNamed(context, '/checkout');
      } else {
        Fluttertoast.showToast(msg: "Added to cart!");
        setState(() => quantity = 1); // Reset local quantity after adding new item
      }
    } else {
      Fluttertoast.showToast(msg: res['message'] ?? "Failed to add to cart");
    }
  }

  String? _getVariantId() {
    final variants = product['variants'] as List?;
    if (variants == null) return null;
    final match = variants.firstWhere((v) {
      final attrs = v is Map ? v['attributes'] as Map? : null;
      if (attrs == null) return false;
      return selectedAttributes.entries.every((e) => attrs[e.key]?.toString() == e.value);
    }, orElse: () => null);
    return match is Map ? match['_id']?.toString() : null;
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator(color: Color(0xFFF97316))));
    }

    if (error.isNotEmpty || product == null) {
      return Scaffold(
        appBar: AppBar(title: const Text("Product")),
        body: Center(child: Text(error.isEmpty ? "Product not found" : error)),
      );
    }

    final wishlistCtx = context.watch<WishlistContext>();
    final isFavorite = wishlistCtx.isInWishlist(_resolveId(product['_id']) ?? "");

    return Scaffold(
      backgroundColor: const Color(0xFFF7F5F0),
      bottomNavigationBar: const MobileBottomNav(),
      body: Stack(
        children: [
          CustomScrollView(
            controller: _scrollController,
            slivers: [
              _buildSliverAppBar(isFavorite, wishlistCtx),
              SliverToBoxAdapter(child: _buildImageGallery()),
              SliverToBoxAdapter(child: _buildProductHeader()),
              SliverToBoxAdapter(child: _buildStockStatus()),
              SliverToBoxAdapter(child: _buildDeliverySection()),
              if (product['businessType'] == "restaurant" && (product['customizationOptions'] as List?)?.isNotEmpty == true)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    child: RestaurantSelections(
                      options: product['customizationOptions'],
                      onSelectionChange: (v) => setState(() => restaurantSelections = v),
                      initialSelections: restaurantSelections,
                    ),
                  ),
                ),
              SliverToBoxAdapter(child: _buildVariantsSection()),
              SliverToBoxAdapter(child: _buildQuantitySelector()),
              SliverToBoxAdapter(child: _buildProductDetails()),
              SliverToBoxAdapter(child: _buildStoreSection()),
              SliverToBoxAdapter(child: _buildRelatedProducts()),
              const SliverToBoxAdapter(child: SizedBox(height: 120)),
            ],
          ),
          if (showStickyProductBar) _buildStickyBar(isFavorite, wishlistCtx),
          _buildBottomBar(),
        ],
      ),
    );
  }

  Widget _buildSliverAppBar(bool isFavorite, WishlistContext wishlistCtx) {
    final cartCtx = context.watch<CartContext>();
    return SliverAppBar(
      expandedHeight: 0,
      floating: true,
      pinned: true,
      backgroundColor: Colors.white,
      elevation: 0,
      leading: Padding(
        padding: const EdgeInsets.all(8.0),
        child: CircleAvatar(
          backgroundColor: Colors.grey[100],
          child: const BackButton(color: Colors.black),
        ),
      ),
      title: Container(
        height: 45,
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFF97316), width: 1.5),
        ),
        child: TextField(
          decoration: InputDecoration(
            hintText: "Search products, stores...",
            hintStyle: TextStyle(color: Colors.grey[500], fontSize: 14),
            prefixIcon: const Icon(LucideIcons.camera, color: Colors.grey, size: 20),
            suffixIcon: Container(
              margin: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFFF97316),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(LucideIcons.search, color: Colors.white, size: 18),
            ),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 10),
          ),
        ),
      ),
      actions: [
        IconButton(
          icon: Icon(isFavorite ? LucideIcons.heart : LucideIcons.heart, color: isFavorite ? Colors.red : Colors.black, size: 20), 
          onPressed: () => wishlistCtx.toggleWishlist(product['_id'].toString()),
        ),
        Stack(
          children: [
            IconButton(
              icon: const Icon(LucideIcons.shoppingCart, color: Colors.black, size: 20), 
              onPressed: () => Navigator.pushNamed(context, '/checkout')
            ),
            if (cartCtx.totalItems > 0)
              Positioned(
                right: 6,
                top: 6,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                  child: Text(
                    "${cartCtx.totalItems}",
                    style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
          ],
        ),
        IconButton(icon: const Icon(LucideIcons.bell, color: Colors.black, size: 20), onPressed: () {}),
        const SizedBox(width: 4),
      ],
    );
  }

  Widget _buildStickyBar(bool isFavorite, WishlistContext wishlistCtx) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        color: Colors.white,
        padding: const EdgeInsets.fromLTRB(16, 48, 16, 12),
        child: Row(
          children: [
            const BackButton(color: Colors.black),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(product['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16), maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text(formatMoney(_computePrice()), style: const TextStyle(color: Color(0xFFF97316), fontWeight: FontWeight.bold, fontSize: 14)),
                ],
              ),
            ),
            IconButton(
              icon: Icon(isFavorite ? LucideIcons.heart : LucideIcons.heart, color: isFavorite ? Colors.red : Colors.black, size: 20),
              onPressed: () => wishlistCtx.toggleWishlist(product['_id'].toString()),
            ),
            IconButton(
              icon: const Icon(LucideIcons.share2, color: Colors.black, size: 20),
              // ignore: deprecated_member_use
          onPressed: () => Share.share("Check out this product: ${product['name']}"),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImageGallery() {
    final photos = (product['photos'] as List? ?? []).toList();
    if (photos.isEmpty && product['image'] != null) photos.add(product['image']);
    if (photos.isEmpty && product['imageUrl'] != null) photos.add(product['imageUrl']);
    if (photos.isEmpty && product['photo'] != null) photos.add(product['photo']);
    if (photos.isEmpty) photos.add("https://via.placeholder.com/400");

    final bType = (product['businessType'] ?? "").toString().toLowerCase();
    final bool isFood = bType.contains("restaurant") || bType.contains("food");
    final foodTypeRaw = product['foodType'] ?? product['details']?['restaurant']?['foodType'];
    final String foodType = (foodTypeRaw ?? "veg").toString().toLowerCase();
    final bool isVeg = foodType.contains("veg") && !foodType.contains("non");

    return Container(
      color: Colors.white,
      child: Stack(
        children: [
          Column(
            children: [
              CarouselSlider(
                options: CarouselOptions(
                  aspectRatio: 1.2,
                  viewportFraction: 1,
                  onPageChanged: (index, reason) => setState(() => selectedImageIndex = index),
                ),
                items: photos.map((url) {
                  return Builder(
                    builder: (BuildContext context) {
                      return ImageUtils.buildImage(url.toString(), fit: BoxFit.contain, width: double.infinity);
                    },
                  );
                }).toList(),
              ),
              if (photos.length > 1)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: photos.asMap().entries.map((entry) {
                      return Container(
                        width: selectedImageIndex == entry.key ? 24 : 6,
                        height: 6,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(3),
                          color: selectedImageIndex == entry.key ? const Color(0xFFF97316) : Colors.grey[300],
                        ),
                      );
                    }).toList(),
                  ),
                ),
            ],
          ),
          if (isFood)
            Positioned(
              top: 16,
              left: 16,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: isVeg ? const Color(0xFF10B981) : Colors.red,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isVeg ? "Veg" : "Non-Veg",
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          Positioned(
            top: 16,
            right: 16,
            child: Column(
              children: [
                CircleAvatar(
                  backgroundColor: Colors.white,
                  child: IconButton(
                    icon: const Icon(LucideIcons.heart, color: Colors.grey, size: 20),
                    onPressed: () => context.read<WishlistContext>().toggleWishlist(product['_id'].toString()),
                  ),
                ),
                const SizedBox(height: 12),
                CircleAvatar(
                  backgroundColor: Colors.white,
                  child: IconButton(
                    icon: const Icon(LucideIcons.share2, color: Colors.grey, size: 20),
                    // ignore: deprecated_member_use
                    onPressed: () => Share.share("Check out this product: ${product['name']}"),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductHeader() {
    final price = _computePrice();
    final originalPrice = double.tryParse((product['totalPrice'] ?? product['mrp'] ?? product['price']).toString()) ?? price;
    final hasDiscount = originalPrice > price;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white, 
        borderRadius: BorderRadius.circular(24), 
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 15, offset: const Offset(0, 5))]
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            product['name'], 
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -0.5)
          ),
          const SizedBox(height: 4),
          Text(
            "${product['category']} • ${product['businessName']}", 
            style: TextStyle(color: Colors.grey[500], fontSize: 13, fontWeight: FontWeight.w500)
          ),
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formatMoney(price), 
                style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w900, color: Colors.black)
              ),
              if (hasDiscount) ...[
                const SizedBox(width: 12),
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    formatMoney(originalPrice), 
                    style: TextStyle(color: Colors.grey[400], decoration: TextDecoration.lineThrough, fontSize: 16)
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStockStatus() {
    final inStock = product['inStock'] != false;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: inStock ? const Color(0xFFF0FDF4) : const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: inStock ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2), width: 1.5),
      ),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: inStock ? const Color(0xFF10B981) : Colors.red,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            inStock ? "In Stock" : "Out of Stock", 
            style: TextStyle(
              color: inStock ? const Color(0xFF166534) : const Color(0xFF991B1B), 
              fontWeight: FontWeight.w900, 
              fontSize: 15,
              letterSpacing: 0.2
            )
          ),
        ],
      ),
    );
  }

  Widget _buildDeliverySection() {
    final auth = context.watch<AuthContext>();
    final addresses = auth.user?['addresses'] as List? ?? [];
    final activeAddress = addresses.isNotEmpty ? addresses[0] : null;

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white, 
        borderRadius: BorderRadius.circular(32),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 10)]
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: const Color(0xFFFFF4EB), borderRadius: BorderRadius.circular(14)),
            child: const Icon(LucideIcons.mapPin, color: Color(0xFFF97316), size: 22),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Deliver to", style: TextStyle(color: Colors.grey, fontSize: 13, fontWeight: FontWeight.w900)),
                const SizedBox(height: 2),
                Text(
                  activeAddress != null 
                    ? "${activeAddress['label'] ?? 'Home'} - ${activeAddress['addressLine1'] ?? activeAddress['formatted']}" 
                    : "+ Add delivery address",
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black87),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const Icon(LucideIcons.chevronRight, color: Colors.grey, size: 20),
        ],
      ),
    );
  }


  Widget _buildVariantsSection() {
    if (product['hasVariants'] != true) return const SizedBox.shrink();
    
    final variants = product['variants'] as List;
    final Map<String, Set<String>> options = {};
    for (var v in variants) {
      final attrs = v['attributes'] as Map;
      attrs.forEach((key, value) {
        options.putIfAbsent(key, () => {}).add(value.toString());
      });
    }

    return Column(
      children: options.entries.map((entry) {
        return Container(
          margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white, 
            borderRadius: BorderRadius.circular(32),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 10)]
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(width: 4, height: 20, decoration: BoxDecoration(color: const Color(0xFFF97316), borderRadius: BorderRadius.circular(2))),
                      const SizedBox(width: 12),
                      Text("Select ${entry.key}", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Colors.black)),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: const Color(0xFFDCFCE7), borderRadius: BorderRadius.circular(20)),
                    child: const Text("In Stock", style: TextStyle(color: Color(0xFF10B981), fontSize: 11, fontWeight: FontWeight.w900)),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: const Color(0xFFFFF7ED), borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFFFEDD5))),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Selected variant price", style: TextStyle(color: Colors.grey[600], fontSize: 13, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text(formatMoney(_computePrice()), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 24, color: Color(0xFFF97316))),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: entry.value.map((opt) {
                  final isSelected = selectedAttributes[entry.key] == opt;
                  return GestureDetector(
                    onTap: () => setState(() => selectedAttributes[entry.key] = opt),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFFF97316) : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: isSelected ? const Color(0xFFF97316) : Colors.grey[200]!, width: 1.5),
                        boxShadow: isSelected ? [BoxShadow(color: const Color(0xFFF97316).withValues(alpha: 0.2), blurRadius: 10, offset: const Offset(0, 4))] : null,
                      ),
                      child: Text(opt, style: TextStyle(color: isSelected ? Colors.white : Colors.black87, fontWeight: FontWeight.w900, fontSize: 14)),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildQuantitySelector() {
    if (product['loose'] == true) {
      final customOptions = product['details']?['grocery']?['customQuantityOptions'] ?? product['customQuantityOptions'];
      final options = (customOptions as List?)?.map((e) => (e as num).toDouble()).toList() ?? [100.0, 250.0, 500.0, 1000.0];
      return Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white, 
          borderRadius: BorderRadius.circular(32),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 10)]
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(width: 4, height: 16, decoration: BoxDecoration(color: const Color(0xFFF97316), borderRadius: BorderRadius.circular(2))),
                const SizedBox(width: 12),
                const Text("SELECT QUANTITY", style: TextStyle(fontWeight: FontWeight.w900, color: Colors.black, fontSize: 14, letterSpacing: 0.5)),
              ],
            ),
            const SizedBox(height: 20),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 4,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.85,
              children: options.map((opt) {
                final isSelected = selectedLooseQuantity == opt;
                return GestureDetector(
                  onTap: () => setState(() => selectedLooseQuantity = opt),
                  child: Container(
                    decoration: BoxDecoration(
                      color: isSelected ? const Color(0xFFF97316) : Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: isSelected ? const Color(0xFFF97316) : Colors.grey[200]!, width: 1.5),
                      boxShadow: isSelected ? [BoxShadow(color: const Color(0xFFF97316).withValues(alpha: 0.2), blurRadius: 8)] : null,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          opt >= 1000 ? "${(opt / 1000).toStringAsFixed(1)} kg" : "${opt.toInt()} g", 
                          style: TextStyle(fontWeight: FontWeight.w900, color: isSelected ? Colors.white : Colors.black, fontSize: 13)
                        ),
                        const SizedBox(height: 6),
                        Text(
                          formatMoney((double.tryParse(product['salePrice']?.toString() ?? product['price']?.toString() ?? "0") ?? 0) * opt / 1000), 
                          style: TextStyle(color: isSelected ? Colors.white70 : Colors.grey[500], fontSize: 11, fontWeight: FontWeight.w600)
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      );
    }

    if (product['unit']?.toString().toUpperCase() == "STRP") {
      return Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(32)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("ENTER QUANTITY", style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 0.5)),
            const SizedBox(height: 20),
            if (((product['details']?['pharmacy']?['sellUnit'] ?? product['sellUnit']) as List?)?.contains("PCS") == true)
              Row(
                children: [
                  _buildModeBtn("PCS", "Tablets"),
                  const SizedBox(width: 12),
                  _buildModeBtn("STRP", "Strips"),
                ],
              ),
            const SizedBox(height: 20),
            TextField(
              keyboardType: TextInputType.number,
              style: const TextStyle(fontWeight: FontWeight.bold),
              decoration: InputDecoration(
                hintText: buyMode == "PCS" ? "Enter tablets qty" : "Enter strips qty",
                filled: true,
                fillColor: Colors.grey[50],
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.all(20),
              ),
              onChanged: (v) => setState(() => tablets = v),
            ),
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white, 
        borderRadius: BorderRadius.circular(32),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 10)]
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(width: 4, height: 16, decoration: BoxDecoration(color: const Color(0xFFF97316), borderRadius: BorderRadius.circular(2))),
              const SizedBox(width: 12),
              const Text("QUANTITY", style: TextStyle(fontWeight: FontWeight.w900, color: Colors.black, fontSize: 14, letterSpacing: 0.5)),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(color: Colors.grey[50], borderRadius: BorderRadius.circular(20)),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(LucideIcons.minusCircle, color: Colors.grey), 
                  onPressed: () => setState(() => quantity = quantity > 1 ? quantity - 1 : 1)
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text("$quantity", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
                ),
                IconButton(
                  icon: const Icon(LucideIcons.plusCircle, color: Color(0xFFF97316)), 
                  onPressed: () => setState(() => quantity++)
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModeBtn(String mode, String label) {
    final isSelected = buyMode == mode;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => buyMode = mode),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFFF97316) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isSelected ? const Color(0xFFF97316) : Colors.grey[300]!),
          ),
          child: Text(label, style: TextStyle(color: isSelected ? Colors.white : Colors.black, fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }

  Widget _buildProductDetails() {
    return Container(
      margin: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white, 
        borderRadius: BorderRadius.circular(32),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 20, offset: const Offset(0, 10))]
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTabHeader(),
          if (activeInfoTab == "details")
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("DETAILS", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, letterSpacing: 0.5)),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      _buildInfoChip("Food Details", const Color(0xFFF0FDF4), const Color(0xFF10B981)),
                      _buildInfoChip(product['unit'] ?? "PCS", Colors.grey[100]!, Colors.black87),
                      _buildInfoChip("Freshly Prepared", const Color(0xFFEFF6FF), const Color(0xFF3B82F6)),
                    ],
                  ),
                  const SizedBox(height: 32),
                  const Text("DESCRIPTION", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, letterSpacing: 0.5)),
                  const SizedBox(height: 12),
                  Text(
                    product['description'] ?? "No description available", 
                    style: TextStyle(color: Colors.grey[600], height: 1.6, fontSize: 15)
                  ),
                  const SizedBox(height: 32),
                  const Text("SPECIFICATIONS", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, letterSpacing: 0.5)),
                  const SizedBox(height: 16),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.grey[200]!),
                    ),
                    child: Column(
                      children: [
                        _buildSpecRow("Category", product['category']),
                        _buildSpecRow("Type", product['businessType'] ?? "Food"),
                        _buildSpecRow("Unit", product['unit'] ?? "PCS"),
                        _buildSpecRow("Seller", product['businessName']),
                        if (product['businessType'] == "restaurant")
                          _buildSpecRow("Food Type", (product['foodType'] ?? "Vegetarian").toString()),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildBusinessDetails(),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInfoChip(String label, Color bgColor, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label, 
        style: TextStyle(color: textColor, fontWeight: FontWeight.w900, fontSize: 13)
      ),
    );
  }

  Widget _buildBusinessDetails() {
    final type = product['businessType']?.toString().toLowerCase();
    final details = product['details'] ?? {};

    if (type == "grocery" && details['grocery'] != null) {
      final g = details['grocery'];
      return _buildDetailSection("Nutritional Info", [
        _buildSpecRow("Calories", g['calories']),
        _buildSpecRow("Proteins", g['proteins']),
        _buildSpecRow("Fats", g['fats']),
      ]);
    }

    if (type == "cloth" && details['cloth'] != null) {
      final c = details['cloth'];
      return _buildDetailSection("Product Info", [
        _buildSpecRow("Material", c['material']),
        _buildSpecRow("Fit", c['fit']),
        _buildSpecRow("Sleeve", c['sleeve']),
        _buildSpecRow("Neck", c['neck']),
      ]);
    }

    if (type == "pharmacy" && details['pharmacy'] != null) {
      final p = details['pharmacy'];
      return _buildDetailSection("Medical Info", [
        _buildSpecRow("Composition", p['composition']),
        _buildSpecRow("Side Effects", p['sideEffects']),
        _buildSpecRow("Usage", p['usageInstructions']),
      ]);
    }

    if (type == "restaurant" && details['restaurant'] != null) {
      final r = details['restaurant'];
      return _buildDetailSection("Nutrition", [
        _buildSpecRow("Calories", r['calories']),
        _buildSpecRow("Proteins", r['proteins']),
        _buildSpecRow("Fats", r['fats']),
      ]);
    }

    return const SizedBox.shrink();
  }

  Widget _buildDetailSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 8),
        ...children,
      ],
    );
  }

  Widget _buildTabHeader() {
    return Row(
      children: [
        _buildTabItem("details", "Details"),
        _buildTabItem("reviews", "Reviews"),
        _buildTabItem("faq", "FAQ"),
      ],
    );
  }

  Widget _buildTabItem(String tab, String label) {
    final isActive = activeInfoTab == tab;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => activeInfoTab = tab),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 20),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: isActive ? const Color(0xFFF97316) : Colors.transparent, 
                width: 3
              )
            )
          ),
          child: Text(
            label, 
            style: TextStyle(
              fontWeight: isActive ? FontWeight.w900 : FontWeight.w600, 
              color: isActive ? Colors.black : Colors.grey[400],
              fontSize: 15
            )
          ),
        ),
      ),
    );
  }

  Widget _buildSpecRow(String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey[500], fontSize: 15, fontWeight: FontWeight.w500)),
          Expanded(
            child: Text(
              value?.toString() ?? "N/A", 
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStoreSection() {
    return Container(
      margin: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white, 
        borderRadius: BorderRadius.circular(32),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 20, offset: const Offset(0, 10))]
      ),
      child: Column(
        children: [
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                child: ImageUtils.buildImage(ImageUtils.extractImageUrl(restaurant ?? {}) ?? "https://via.placeholder.com/800x400", height: 160, width: double.infinity, fit: BoxFit.cover),
              ),
              Positioned(
                bottom: 16,
                left: 16,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product['businessName'] ?? "Store", 
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 20, shadows: [Shadow(color: Colors.black54, blurRadius: 10)])
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: () {
                        final storeId = restaurant?['_id']?.toString() ?? product['businessId']?.toString();
                        if (storeId != null) {
                          Navigator.pushNamed(context, '/restaurant/$storeId', arguments: {'restaurant': restaurant, 'businessType': product['businessType']});
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.black.withValues(alpha: 0.5), 
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Colors.white24)),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0)
                      ),
                      child: const Text("Visit Store", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                _buildStoreFeature(LucideIcons.shieldCheck, "Secure Pay", const Color(0xFFF0FDF4), const Color(0xFF10B981)),
                const SizedBox(width: 12),
                _buildStoreFeature(LucideIcons.refreshCcw, "Easy Return", const Color(0xFFEFF6FF), const Color(0xFF3B82F6)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: GestureDetector(
              onTap: () {
                final storeId = restaurant?['_id']?.toString() ?? product['businessId']?.toString();
                if (storeId != null) {
                  Navigator.pushNamed(context, '/restaurant/$storeId', arguments: {'restaurant': restaurant, 'businessType': product['businessType']});
                }
              },
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: Colors.grey[50], borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.grey[200]!)),
                child: Row(
                  children: [
                    const Icon(LucideIcons.store, color: Color(0xFFF97316), size: 18),
                    const SizedBox(width: 12),
                    const Expanded(child: Text("View More Products From Store", style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13))),
                    const Icon(LucideIcons.chevronRight, color: Colors.grey, size: 18),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStoreFeature(IconData icon, String label, Color bgColor, Color iconColor) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(20)),
        child: Column(
          children: [
            Icon(icon, color: iconColor, size: 20),
            const SizedBox(height: 8),
            Text(label, style: TextStyle(color: iconColor, fontWeight: FontWeight.w900, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _buildRelatedProducts() {
    if (relatedProducts.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text("You might also like", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        ),
        SizedBox(
          height: 180,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: relatedProducts.length,
            itemBuilder: (context, index) {
              final item = relatedProducts[index];
              return GestureDetector(
                onTap: () => Navigator.pushNamed(context, '/product/${item['_id']}', arguments: {'productId': item['_id'].toString()}),
                child: Container(
                  width: 120,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: ImageUtils.buildImage(ImageUtils.extractImageUrl(item), fit: BoxFit.contain)),
                      const SizedBox(height: 4),
                      Text(item['name'], maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text(formatMoney(double.tryParse((item['salePrice'] ?? item['price']).toString()) ?? 0.0), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900)),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  String get resolvedFoodType {
    if (product == null) return "veg";
    final name = (product['businessName'] ?? restaurant?['name'] ?? "").toString().toLowerCase();
    if (name.contains("pantul gari") || name.contains("srivari tiffins")) {
      return "veg";
    }
    return (product['foodType'] ?? "veg").toString().toLowerCase();
  }  Widget _buildBottomBar() {
    final cartCtx = context.watch<CartContext>();
    final String pId = _resolveId(product?['_id']) ?? "";
    final int cartQty = cartCtx.getItemQuantity(pId);
    final Map<String, dynamic>? cartItem = cartCtx.getCartItem(pId);
    
    // Use price from cart if item is already added, otherwise use computed price from selection
    final double unitPrice = (cartItem != null && cartItem['unitPrice'] != null)
        ? (double.tryParse(cartItem['unitPrice'].toString()) ?? _computePrice())
        : _computePrice();

    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        child: Row(
          children: [
            // Left Action Button (Price Pill / Preview)
            Expanded(
              flex: 6,
              child: GestureDetector(
                onTap: cartQty > 0 ? () => Navigator.pushNamed(context, '/checkout') : null,
                child: Container(
                  height: 64,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF97316),
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFF97316).withValues(alpha: 0.35),
                        blurRadius: 12,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              formatMoney(unitPrice * (cartQty > 0 ? cartQty : quantity)),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 18,
                                letterSpacing: -0.5,
                              ),
                            ),
                            Row(
                              children: const [
                                Icon(LucideIcons.tag, color: Colors.white, size: 12),
                                SizedBox(width: 4),
                                Text(
                                  "Ready to add",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.25),
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          "${cartQty > 0 ? cartQty : quantity}",
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            // Right Section: Add to Basket or Quantity Selector
            Expanded(
              flex: 4,
              child: cartQty == 0
                  ? GestureDetector(
                      onTap: addingToCart ? null : () async { await _handleAddToCart(); },
                      child: Container(
                        height: 64,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFF97316), width: 1.5),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (addingToCart)
                              const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF10B981)))
                            else ...[
                              const Icon(LucideIcons.shoppingCart, color: Color(0xFF10B981), size: 20),
                              const SizedBox(width: 8),
                              const Text(
                                "Add to Basket",
                                style: TextStyle(
                                  color: Color(0xFF10B981),
                                  fontWeight: FontWeight.w900,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    )
                  : Container(
                      height: 64,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF7F5F0),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: addingToCart
                        ? const Center(child: SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Color(0xFFF97316), strokeWidth: 2)))
                        : Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          GestureDetector(
                            onTap: addingToCart ? null : () async {
                              setState(() => addingToCart = true);
                              await cartCtx.decrementItem(pId);
                              if (mounted) setState(() => addingToCart = false);
                            },
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: const BoxDecoration(
                                color: Color(0xFFFEF3C7),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                LucideIcons.minus,
                                size: 18,
                                color: Color(0xFFD97706),
                              ),
                            ),
                          ),
                          Text(
                            "$cartQty",
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                          GestureDetector(
                            onTap: addingToCart ? null : () async {
                              setState(() => addingToCart = true);
                              await cartCtx.incrementItem(pId);
                              if (mounted) setState(() => addingToCart = false);
                            },
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: const BoxDecoration(
                                color: Color(0xFFF97316),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                LucideIcons.plus,
                                size: 18,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Future<bool?> _showResetCartDialog(BuildContext context, String otherStoreName, String currentStoreName) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          "Replace cart item?",
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        content: Text(
          "Your cart contains items from '$otherStoreName'. Do you want to discard the selection and add items from '$currentStoreName' instead?",
          style: const TextStyle(color: Color(0xFF64748B), height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              "No, Keep existing",
              style: TextStyle(color: Color(0xFF94A3B8), fontWeight: FontWeight.bold),
            ),
          ),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 8),
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF97316),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
              child: const Text("Yes, Reset Cart", style: TextStyle(fontWeight: FontWeight.w900)),
            ),
          ),
        ],
      ),
    );
  }
}
