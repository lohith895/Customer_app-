import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import 'package:shimmer/shimmer.dart';

import '../api/api.dart';
import '../context/cart_context.dart';
import '../context/wishlist_context.dart';
import '../utils/checkout_utils.dart';
import '../utils/image_utils.dart';
import '../widgets/mobile_navbar.dart';

class MobileCollectionProductsPage extends StatefulWidget {
  static const String routeName = '/collection';

  const MobileCollectionProductsPage({super.key});

  @override
  State<MobileCollectionProductsPage> createState() => _MobileCollectionProductsPageState();
}

class _MobileCollectionProductsPageState extends State<MobileCollectionProductsPage> {
  final ScrollController _scrollController = ScrollController();
  
  // Configuration
  String _collectionType = "new-arrivals";
  String _selectedCategory = "";
  final int _fetchLimit = 20;

  // Data State
  List<dynamic> _items = [];
  int _currentPage = 1;
  bool _isLoading = true;
  bool _isFetchingNextPage = false;
  bool _hasMore = true;
  bool _isScrolled = false;

  final Map<String, dynamic> _collectionConfig = {
    "new-arrivals": {
      "title": "New Arrivals",
      "subtitle": "Latest products from stores near you",
      "fetchMode": "new-arrivals",
    },
    "featured": {
      "title": "Featured Products",
      "subtitle": "Popular picks from food, grocery, and medicine",
      "fetchMode": "featured",
    },
    "hot-selling": {
      "title": "Hot Selling",
      "subtitle": "Fast moving items customers buy the most",
      "fetchMode": "hot-selling",
    },
    "flash-sale": {
      "title": "Flash Sales",
      "subtitle": "Limited time offers you don't want to miss",
      "fetchMode": "flash-sale",
    },
  };

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _initData());
  }

  void _onScroll() {
    if (_scrollController.offset > 50 && !_isScrolled) {
      setState(() => _isScrolled = true);
    } else if (_scrollController.offset <= 50 && _isScrolled) {
      setState(() => _isScrolled = false);
    }

    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent * 0.8) {
      if (!_isFetchingNextPage && _hasMore) {
        _fetchNextPage();
      }
    }
  }

  Future<void> _initData() async {
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    if (args != null) {
      setState(() {
        _collectionType = args['type'] ?? "new-arrivals";
        _selectedCategory = args['category'] ?? "";
      });
    }
    await _refreshItems();
  }

  Future<void> _refreshItems() async {
    setState(() {
      _isLoading = true;
      _currentPage = 1;
      _items = [];
      _hasMore = true;
    });
    await _fetchItems();
  }

  Future<void> _fetchItems() async {
    final mode = _collectionConfig[_collectionType]?['fetchMode'] ?? "new-arrivals";
    try {
      dynamic data;
      if (mode == "new-arrivals") {
        data = await Api.get('/api/products/new-arrivals?page=$_currentPage&limit=$_fetchLimit${_selectedCategory.isNotEmpty ? "&category=$_selectedCategory" : ""}');
      } else if (mode == "featured") {
        final endpoint = _selectedCategory.isNotEmpty ? '/api/menu/public/by-business-type' : '/api/menu/public/all-products';
        data = await Api.get('$endpoint?page=$_currentPage&limit=$_fetchLimit${_selectedCategory.isNotEmpty ? "&type=$_selectedCategory" : ""}');
      } else if (mode == "flash-sale") {
        data = await Api.get('/api/flashsales/active');
      } else {
        data = await Api.get('/api/products/hot-selling?page=$_currentPage&limit=$_fetchLimit');
      }

      List rawItems = (data is List) ? data : (data?['data'] is List ? data['data'] : (data?['data']?['items'] ?? []));
      
      if (mode == "flash-sale") {
        final List<dynamic> flattened = [];
        for (var sale in rawItems) {
          final products = sale['products'] as List? ?? [];
          for (var p in products) {
            if (p['isActive'] == true) {
              flattened.add({
                ...p,
                'saleId': sale['_id'],
                'saleName': sale['name'],
                'businessId': p['businessId'] ?? sale['businessId'],
              });
            }
          }
        }
        rawItems = flattened;
      }
      
      List<dynamic> normalized = rawItems.map((item) {
        final Map<String, dynamic> m = Map.of(item);
        m['businessType'] = m['businessType'] ?? m['type'] ?? CheckoutUtils.resolveBusinessType(m);
        m['restaurantName'] = m['restaurantName'] ?? m['businessName'] ?? m['storeName'];
        return m;
      }).toList();

      if (mode == "hot-selling" && _selectedCategory.isNotEmpty) {
        normalized = normalized.where((i) => CheckoutUtils.resolveBusinessType(i) == _selectedCategory).toList();
      }

      setState(() {
        if (_currentPage == 1) {
          _items = normalized;
        } else {
          _items.addAll(normalized);
        }
        _hasMore = normalized.length == _fetchLimit;
        _isLoading = false;
        _isFetchingNextPage = false;
      });
    } catch (e) {
      debugPrint("Fetch items error: $e");
      setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchNextPage() async {
    setState(() => _isFetchingNextPage = true);
    _currentPage++;
    await _fetchItems();
  }

  @override
  Widget build(BuildContext context) {
    final config = _collectionConfig[_collectionType] ?? _collectionConfig["new-arrivals"];
    
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            MobileNavbar(isScrolled: _isScrolled),
            _buildCategoryFilter(),
            Expanded(
              child: _isLoading 
                ? _buildGridSkeleton()
                  : RefreshIndicator(
                    onRefresh: _refreshItems,
                    child: CustomScrollView(
                      controller: _scrollController,
                      slivers: [
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: _buildHeader(config),
                          ),
                        ),
                        SliverPadding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          sliver: _buildProductGridSliver(),
                        ),
                        if (_isFetchingNextPage)
                          const SliverToBoxAdapter(
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 16),
                              child: Center(child: CircularProgressIndicator(color: Colors.orange)),
                            ),
                          ),
                        const SliverToBoxAdapter(child: SizedBox(height: 40)),
                      ],
                    ),
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(Map<String, dynamic> config) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(config['title'], style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF0F172A))),
        const SizedBox(height: 4),
        Text(config['subtitle'], style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
      ],
    );
  }

  Widget _buildCategoryFilter() {
    final filters = [
      {"label": "All", "value": ""},
      {"label": "Food", "value": "restaurant"},
      {"label": "Grocery", "value": "grocery"},
      {"label": "Medicines", "value": "pharmacy"},
    ];
    
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: filters.length,
        itemBuilder: (context, index) {
          final f = filters[index];
          final active = _selectedCategory == f['value'];
          return GestureDetector(
            onTap: () {
              setState(() => _selectedCategory = f['value']!);
              _refreshItems();
            },
            child: Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              decoration: BoxDecoration(
                color: active ? Colors.orange : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Center(
                child: Text(f['label']!, style: TextStyle(
                  color: active ? Colors.white : const Color(0xFF475569),
                  fontSize: 12, fontWeight: FontWeight.w600,
                )),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildProductGridSliver() {
    if (_items.isEmpty) {
      return SliverToBoxAdapter(
        child: Container(
          height: 200, alignment: Alignment.center,
          child: Text("No products found for this section.", style: TextStyle(color: Colors.grey)),
        ),
      );
    }

    return SliverGrid(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3, crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: 0.55,
      ),
      delegate: SliverChildBuilderDelegate(
        (context, index) => _ProductCard(
          item: _items[index],
          onAdd: () => _handleAddToCart(_items[index]),
        ),
        childCount: _items.length,
      ),
    );
  }

  void _handleAddToCart(Map<String, dynamic> item) {
    if (item['loose'] == true) {
      _showLooseModal(item);
    } else {
      Provider.of<CartContext>(context, listen: false).addToCart(
        productId: item['_id'] ?? item['id'],
        restaurantId: item['restaurantId'] ?? item['businessId'],
        restaurantName: item['restaurantName'] ?? "Store",
        itemDetails: item,
      );
    }
  }

  void _showLooseModal(Map<String, dynamic> item) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (c) => _LooseModal(item: item),
    );
  }

  Widget _buildGridSkeleton() {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!, highlightColor: Colors.grey[100]!,
      child: GridView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: 9,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3, crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: 0.55,
        ),
        itemBuilder: (_, __) => Container(decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18))),
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  final Map<String, dynamic> item;
  final VoidCallback onAdd;

  const _ProductCard({required this.item, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final id = item['_id'] ?? item['id'];
    final image = ImageUtils.extractImageUrl(item);
    final price = (item['salePrice'] ?? item['totalPrice'] ?? item['price'] ?? 0.0).toDouble();
    final discount = (item['discount'] ?? 0).round();

    final wishlist = Provider.of<WishlistContext>(context);
    final isWishlisted = wishlist.isInWishlist(id);

    final cart = Provider.of<CartContext>(context);
    final qty = cart.getItemQuantity(id);

    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, '/product/$id', arguments: {'productId': id}),
      child: Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Stack(children: [
              Container(
                decoration: BoxDecoration(color: const Color(0xFFF6F7FB), borderRadius: BorderRadius.circular(18)),
                child: Center(child: ImageUtils.buildImage(image, fit: BoxFit.contain, errorWidget: const Icon(Icons.shopping_basket))),
              ),
              if (discount > 0)
                Positioned(top: 0, left: 0, child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: const BoxDecoration(color: Color(0xFF047857), borderRadius: BorderRadius.only(topLeft: Radius.circular(18), bottomRight: Radius.circular(12))),
                  child: Text("$discount% OFF", style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold)),
                )),
              Positioned(top: 8, right: 8, child: GestureDetector(
                onTap: () => wishlist.toggleWishlist(item['_id'] ?? item['id']),
                child: CircleAvatar(radius: 12, backgroundColor: isWishlisted ? Colors.red : Colors.white, child: Icon(Icons.favorite, size: 12, color: isWishlisted ? Colors.white : Colors.grey)),
              )),
              Positioned(bottom: 8, right: 8, child: qty > 0 ? _buildCounter(cart, id) : GestureDetector(
                onTap: onAdd,
                child: Container(decoration: BoxDecoration(color: Colors.white, border: Border.all(color: const Color(0xFF1976F3)), borderRadius: BorderRadius.circular(8)), padding: const EdgeInsets.all(4), child: const Icon(Icons.add, size: 16, color: Color(0xFF1976F3))),
              )),
            ])),
            Padding(
              padding: const EdgeInsets.all(6),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(item['name'] ?? "", style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Row(children: [
                  const Icon(Icons.store, size: 10, color: Colors.grey),
                  const SizedBox(width: 4),
                  Expanded(child: Text(item['restaurantName'] ?? item['businessName'] ?? "", style: const TextStyle(fontSize: 8, color: Colors.grey), maxLines: 1, overflow: TextOverflow.ellipsis)),
                ]),
                const SizedBox(height: 4),
                Text("Rs.${price.toStringAsFixed(0)}", style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900)),
              ]),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildCounter(CartContext cart, String id) {
    return Container(
      height: 28, decoration: BoxDecoration(color: const Color(0xFF1976F3), borderRadius: BorderRadius.circular(8)),
      child: Row(children: [
        IconButton(onPressed: () => cart.decrementItem(id), icon: const Icon(Icons.remove, size: 12, color: Colors.white), padding: EdgeInsets.zero, constraints: const BoxConstraints(minWidth: 28)),
        Text("${cart.getItemQuantity(id)}", style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
        IconButton(onPressed: () => cart.incrementItem(id), icon: const Icon(Icons.add, size: 12, color: Colors.white), padding: EdgeInsets.zero, constraints: const BoxConstraints(minWidth: 28)),
      ]),
    );
  }
}

class _LooseModal extends StatefulWidget {
  final Map<String, dynamic> item;
  const _LooseModal({required this.item});

  @override
  State<_LooseModal> createState() => _LooseModalState();
}

class _LooseModalState extends State<_LooseModal> {
  int? _selected;
  final List<int> _options = [100, 250, 500, 750, 1000];

  @override
  void initState() {
    super.initState();
    _selected = (widget.item['customQuantityOptions'] as List?)?.first ?? _options[0];
  }

  @override
  Widget build(BuildContext context) {
    final basePrice = (widget.item['salePrice'] ?? widget.item['price'] ?? 0.0).toDouble();
    return Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text("Select Quantity", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 20),
          ...(_options).map((o) {
            final active = _selected == o;
            return GestureDetector(
              onTap: () => setState(() => _selected = o),
              child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: active ? Colors.orange.shade50 : Colors.white,
                  border: Border.all(color: active ? Colors.orange : Colors.grey.shade200),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Text(CheckoutUtils.getQuantityLabel(o, widget.item['unit']), style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text("Rs.${CheckoutUtils.calculateLoosePrice(basePrice, o).toStringAsFixed(2)}"),
                ]),
              ),
            );
          }),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () {
              Provider.of<CartContext>(context, listen: false).addToCart(
                productId: widget.item['_id'] ?? widget.item['id'],
                restaurantId: widget.item['restaurantId'] ?? widget.item['businessId'],
                restaurantName: widget.item['restaurantName'] ?? "Store",
                looseQuantity: _selected!.toDouble(),
                itemDetails: widget.item,
              );
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, minimumSize: const Size(double.infinity, 50)),
            child: const Text("Confirm & Add"),
          )
        ],
      ),
    );
  }
}
