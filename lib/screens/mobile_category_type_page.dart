import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../api/api.dart';
import '../context/cart_context.dart';
import '../context/wishlist_context.dart';
import '../hooks/use_all_businesses.dart';
import '../widgets/mobile_navbar.dart';
import '../utils/image_utils.dart';
import '../widgets/floating_product_action_bar.dart';
import '../widgets/modern_product_card.dart';
import 'package:fluttertoast/fluttertoast.dart';
import '../widgets/modals/order_via_chat_modal.dart';

// --- Constants & Config ---
final Map<String, dynamic> typeConfig = {
  'grocery': {
    'label': 'Groceries',
    'color': Colors.green[600],
    'activeColor': Colors.green[500],
    'bannerImage': 'uploads/category-grocery.jpeg',
    'bannerOffer': 'Groceries',
  },
  'pharmacy': {
    'label': 'Medicines',
    'color': Colors.lightBlue[600],
    'activeColor': Colors.lightBlue[500],
    'bannerImage': 'uploads/category-pharmacy.jpg',
    'bannerOffer': 'Daily Care',
  },
  'restaurant': {
    'label': 'Food',
    'color': Colors.orange[600],
    'activeColor': Colors.orange[500],
    'bannerImage': 'uploads/category-restaurant.jpeg',
    'bannerOffer': 'Tasty Picks',
  },
  'cloth': {
    'label': 'Fashion',
    'color': Colors.pink[600],
    'activeColor': Colors.pink[500],
    'bannerImage': 'uploads/category-clothing.jpeg',
    'bannerOffer': '40% Off',
  },
};

String normalizeKey(String? value) {
  if (value == null) return "";
  return value.toLowerCase().trim().replaceAll(RegExp(r'[,.\-_\s&]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');
}

String normalizeBusinessType(String? value) {
  final raw = (value ?? "").trim().toLowerCase();
  if (raw == "") return "";
  if (["restaurant", "food", "foods", "hotel", "hotels", "cafe", "cafes"].contains(raw)) return "restaurant";
  if (["pharmacy", "medicine", "medicines", "medical", "medicals"].contains(raw)) return "pharmacy";
  if (["grocery", "groceries", "kirana"].contains(raw)) return "grocery";
  if (["cloth", "clothing", "fashion", "apparel"].contains(raw)) return "cloth";
  return raw;
}

// --- Helper Components ---

class DealCard extends StatelessWidget {
  final Map<String, dynamic> offer;
  final VoidCallback onClick;

  const DealCard({super.key, required this.offer, required this.onClick});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onClick,
      child: Container(
        width: 118,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFEEFBF4),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE8F5E9)),
          boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 28, width: 28,
              decoration: const BoxDecoration(color: Colors.green, shape: BoxShape.circle),
              child: const Icon(Icons.percent, size: 14, color: Colors.white),
            ),
            const SizedBox(height: 8),
            Text(offer['eyebrow'] ?? "", style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Colors.black54, letterSpacing: 1.2)),
            const SizedBox(height: 4),
            Text(offer['value'] ?? "", style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, height: 1.0)),
            const SizedBox(height: 8),
            Text(offer['subtitle'] ?? "", style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Colors.grey)),
          ],
        ),
      ),
    );
  }
}

class StoreCard extends StatelessWidget {
  final Map<String, dynamic> store;
  final String type;
  final Function(Map<String, dynamic>) onClick;

  const StoreCard({super.key, required this.store, required this.type, required this.onClick});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onClick(store),
      child: Container(
        width: 156,
        clipBehavior: Clip.hardEdge,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade100),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 4))],
        ),
        child: Column(
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                  child: ImageUtils.buildImage(
                    store['imageUrl'] ?? 'uploads/generic_image.png',
                    height: 104, width: double.infinity, fit: BoxFit.cover,
                    errorWidget: Container(color: Colors.grey.shade200, height: 104),
                  ),
                ),
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [Colors.black.withValues(alpha: 0.6), Colors.transparent]),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 8, left: 8, right: 8,
                  child: Text(store['name'] ?? "", style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("${store['distance'] ?? 'Nearby'} km away", style: const TextStyle(fontSize: 11, color: Colors.grey)),
                  const SizedBox(height: 6),
                  Text(store['online'] == true ? "Open now" : "Tap to explore", style: const TextStyle(fontSize: 10, color: Colors.black45)),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }
}

// --- Main Page ---

class MobileCategoryTypePage extends StatefulWidget {
  static const String routeName = '/products/category';
  final String? type;

  const MobileCategoryTypePage({super.key, this.type});

  @override
  State<MobileCategoryTypePage> createState() => _MobileCategoryTypePageState();
}

class _MobileCategoryTypePageState extends State<MobileCategoryTypePage> {
  late String currentType;
  final ScrollController _mainScrollController = ScrollController();
  final Map<String, ScrollController> _rowControllers = {};
  
  bool isScrolled = false;
  bool categoriesLoading = true;
  bool focusedCategoryLoading = false;
  bool focusedCategoryHasMore = false;
  int focusedCategoryPage = 1;
  
  String? selectedCategoryKey;
  Map<String, String?> selectedSubs = {};
  List categories = [];
  List items = [];
  List focusedCategoryItems = [];
  List sectionDeals = [];
  Map<String, bool> updatingQuantity = {};
  String viewMode = "image"; // "image" or "list"

  @override
  void initState() {
    super.initState();
    currentType = widget.type ?? "grocery";
    _mainScrollController.addListener(_onMainScroll);
    _initFetch();
  }

  void _onMainScroll() {
    if (_mainScrollController.offset > 50 && !isScrolled) {
      setState(() => isScrolled = true);
    } else if (_mainScrollController.offset <= 50 && isScrolled) {
      setState(() => isScrolled = false);
    }
    
    // Infinite loading for focused category
    if (selectedCategoryKey != null && focusedCategoryHasMore && !focusedCategoryLoading) {
      if (_mainScrollController.position.pixels >= _mainScrollController.position.maxScrollExtent - 400) {
        _fetchMoreFocusedItems();
      }
    }
  }

  @override
  void dispose() {
    _mainScrollController.dispose();
    _rowControllers.forEach((k, v) => v.dispose());
    super.dispose();
  }

  Future<void> _initFetch() async {
    setState(() => categoriesLoading = true);
    try {
      final results = await Future.wait([
        Api.get('/api/categories?businessType=$currentType'),
        Api.get('/api/menu/public/by-business-type?type=$currentType&page=1&limit=8&includeCategories=true&skipTotal=true'),
      ]);

      if (!mounted) return;
      setState(() {
        categories = _mergeCategories(results[0], results[1]);
        items = results[1]?['data']?['items'] ?? [];
        categoriesLoading = false;
      });
      _fetchDeals();
    } catch (e) {
      if (!mounted) return;
      setState(() => categoriesLoading = false);
    }
  }

  Future<void> _fetchDeals() async {
    final businesses = Provider.of<AllBusinessesProvider>(context, listen: false).data;
    final typed = businesses.where((b) => normalizeBusinessType(b['type']) == currentType).take(3).toList();
    
    if (typed.isEmpty) return;

    final List deals = [];
    for (var b in typed) {
      final res = await Api.get('/api/promocodes/active?businessId=${b['_id']}');
      if (res?['promoCodes'] != null) {
        for (var p in res['promoCodes']) {
          deals.add({
            'id': p['_id'],
            'eyebrow': p['discountType'] == 'free_delivery' ? 'FREE' : 'FLAT',
            'value': p['discountType'] == 'percentage' ? "${p['discount']}% OFF" : "₹${p['discount']} OFF",
            'subtitle': "above ₹${p['minimumOrderAmount']}",
          });
        }
      }
    }
    if (!mounted) return;
    setState(() => sectionDeals = deals.take(8).toList());
  }

  List _mergeCategories(dynamic res1, dynamic res2) {
    final Map<String, dynamic> merged = {};
    void add(dynamic list) {
      if (list is! List) return;
      for (var c in list) {
        final key = normalizeKey(c['key'] ?? c['category'] ?? c['name']);
        if (key != "" && !merged.containsKey(key)) {
          merged[key] = {
            'key': c['key'] ?? c['category'] ?? c['name'],
            'name': c['name'] ?? c['category'] ?? c['key'],
            'image': c['image']
          };
        }
      }
    }
    add(res1 is Map ? res1['data'] ?? res1['categories'] : res1);
    add(res2?['data']?['categories']);
    return merged.values.toList();
  }

  Future<void> _fetchMoreFocusedItems() async {
    setState(() => focusedCategoryLoading = true);
    try {
      final cat = categories.firstWhere((c) => normalizeKey(c['key']) == selectedCategoryKey);
      final sub = selectedSubs[selectedCategoryKey];
      final nextPage = focusedCategoryPage + 1;
      
      final res = await Api.get('/api/menu/public/by-business-type?type=$currentType&category=${cat['key']}&page=$nextPage&limit=8&skipTotal=true${sub != null ? "&subcategory=$sub" : ""}' );
      final newItems = res?['data']?['items'] ?? [];
      
      if (!mounted) return;
      setState(() {
        focusedCategoryItems.addAll(newItems);
        focusedCategoryHasMore = res?['data']?['hasMore'] == true && newItems.isNotEmpty;
        focusedCategoryPage = nextPage;
        focusedCategoryLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => focusedCategoryLoading = false);
    }
  }

  void _handleCategoryClick(String key) {
    if (selectedCategoryKey == key) {
      setState(() => selectedCategoryKey = null);
      return;
    }
    setState(() {
      selectedCategoryKey = key;
      focusedCategoryPage = 1;
      focusedCategoryItems = [];
      focusedCategoryLoading = true;
    });
    _fetchMoreFocusedItems();
  }

  @override
  Widget build(BuildContext context) {
    final config = typeConfig[currentType] ?? typeConfig['grocery'];
    final businesses = Provider.of<AllBusinessesProvider>(context).data;
    final topStores = businesses.where((b) => normalizeBusinessType(b['type']) == currentType).take(10).toList();

    return Scaffold(
      backgroundColor: Colors.white,
      body: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          } else {
            Navigator.pushReplacementNamed(context, '/');
          }
        },
        child: SafeArea(
          child: Stack(
            children: [
              Column(
                children: [
                  MobileNavbar(isScrolled: isScrolled, onSearch: (q) {}),
                  
                  // Sticky Business Type Row
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: isScrolled ? 8 : 12),
                    decoration: BoxDecoration(color: Colors.white, boxShadow: [if(isScrolled) BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4, offset: const Offset(0, 2))]),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: typeConfig.keys.map((t) {
                          final active = currentType == t;
                          final cfg = typeConfig[t];
                          return GestureDetector(
                            onTap: () {
                              setState(() { currentType = t; selectedCategoryKey = null; _initFetch(); });
                            },
                            child: Container(
                              margin: const EdgeInsets.only(right: 12),
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              decoration: BoxDecoration(
                                color: active ? cfg['activeColor'] : Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(cfg['label'], style: TextStyle(color: active ? Colors.white : Colors.black, fontWeight: FontWeight.bold, fontSize: 13)),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),

                  Expanded(
                    child: SingleChildScrollView(
                      controller: _mainScrollController,
                      child: Column(
                        children: [
                          if (selectedCategoryKey == null) ...[
                            // Banner
                            Container(
                              decoration: BoxDecoration(borderRadius: BorderRadius.circular(24)),
                              child: Stack(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(24),
                                    child: ImageUtils.buildImage(config['bannerImage'], height: 148, width: double.infinity, fit: BoxFit.cover),
                                  ),
                                  Container(decoration: BoxDecoration(borderRadius: BorderRadius.circular(24), gradient: LinearGradient(colors: [Colors.orange.withValues(alpha: 0.7), Colors.transparent]))),
                                  Padding(
                                    padding: const EdgeInsets.all(20),
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(config['bannerOffer'], style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900)),
                                        const Text("Fresh picks for you", style: TextStyle(color: Colors.white70, fontSize: 12)),
                                      ],
                                    ),
                                  )
                                ],
                              ),
                            ),

                            // Categories Row
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text("${config['label']} Categories", style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: config['color'])),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              height: 90,
                              child: ListView.builder(
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                scrollDirection: Axis.horizontal,
                                itemCount: categories.length + 1,
                                itemBuilder: (context, idx) {
                                  if (idx == 0) return _buildCatCircle("all", "All", null, true);
                                  final cat = categories[idx-1];
                                  return _buildCatCircle(cat['key'], cat['name'], cat['image'], false);
                                },
                              ),
                            ),
                          ],

                          // Focused View or Rows
                          if (selectedCategoryKey != null) ...[
                            _buildFocusedView()
                          ] else ...[
                            _buildSections(topStores)
                          ],
                          
                          const SizedBox(height: 100),
                        ],
                      ),
                    ),
                  )
                ],
              ),
              
              // Floating Action Bar for all categories
              if (selectedCategoryKey != null)
                Positioned(
                  bottom: 20,
                  left: 0,
                  right: 0,
                  child: FloatingProductActionBar(
                    viewMode: viewMode,
                    onViewModeChanged: (v) => setState(() => viewMode = v),
                    onSortTap: () => Fluttertoast.showToast(msg: "Sort coming soon!"),
                    onFilterTap: () => Fluttertoast.showToast(msg: "Filter coming soon!"),
                    onOrderChatTap: () {
                      showDialog(
                        context: context,
                        barrierDismissible: true,
                        builder: (context) => OrderViaChatModal(
                          restaurantId: items.isNotEmpty 
                              ? (items[0]['businessId'] ?? items[0]['restaurantId']).toString() 
                              : "",
                          restaurantName: items.isNotEmpty 
                              ? (items[0]['businessName'] ?? items[0]['restaurantName'] ?? "Store") 
                              : "Store",
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCatCircle(String key, String name, String? image, bool isAll) {
    final normKey = normalizeKey(key);
    final active = (isAll && selectedCategoryKey == null) || (selectedCategoryKey == normKey);
    return GestureDetector(
      onTap: () => _handleCategoryClick(normKey),
      child: Container(
        width: 65, margin: const EdgeInsets.only(right: 12),
        child: Column(
          children: [
            Container(
              height: 52, width: 52,
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: active ? Colors.orange : Colors.grey.shade200, width: 2)),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(26),
                child: isAll 
                  ? Container(color: active ? Colors.orange : Colors.orange.shade50, child: Center(child: Text("ALL", style: TextStyle(color: active ? Colors.white : Colors.orange, fontWeight: FontWeight.w900, fontSize: 12))))
                  : ImageUtils.buildImage(image, fit: BoxFit.cover),
              ),
            ),
            const SizedBox(height: 6),
            Text(name, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: active ? Colors.orange : Colors.black87), maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }

  Widget _buildSections(List topStores) {
    return Column(
      children: [
        // New Arrivals
        _buildRowHeader("New Arrivals", "new_arrivals"),
        _buildHorizontalItems(items.take(10).toList(), "new_arrivals"),

        // Top Stores
        if (topStores.isNotEmpty) ...[
          _buildRowHeader("Top Stores", "stores"),
          _buildHorizontalStores(topStores),
        ],

        // Offers
        if (sectionDeals.isNotEmpty) ...[
          _buildRowHeader("Offers", "offers"),
          _buildHorizontalOffers(sectionDeals),
        ],

        // Grouped Categories
        ...categories.take(5).map((cat) {
          final catKey = normalizeKey(cat['key']);
          final catItems = items.where((i) => normalizeKey(i['category']) == catKey).toList();
          if (catItems.isEmpty) return const SizedBox.shrink();
          return Column(
            children: [
              _buildRowHeader(cat['name'], catKey),
              _buildHorizontalItems(catItems, catKey),
            ],
          );
        }),
      ],
    );
  }

  Widget _buildRowHeader(String title, String key) {
    if (!_rowControllers.containsKey(key)) _rowControllers[key] = ScrollController();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
          Row(
            children: [
              _scrollBtn(Icons.chevron_left, () => _rowControllers[key]?.animateTo((_rowControllers[key]?.offset ?? 0) - 200, duration: const Duration(milliseconds: 300), curve: Curves.ease)),
              const SizedBox(width: 8),
              _scrollBtn(Icons.chevron_right, () => _rowControllers[key]?.animateTo((_rowControllers[key]?.offset ?? 0) + 200, duration: const Duration(milliseconds: 300), curve: Curves.ease)),
            ],
          )
        ],
      ),
    );
  }

  Widget _scrollBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 28, width: 28,
        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.grey.shade200), color: Colors.white),
        child: Icon(icon, size: 16, color: Colors.black54),
      ),
    );
  }

  Widget _buildHorizontalItems(List list, String key) {
    return SizedBox(
      height: 230,
      child: ListView.builder(
        controller: _rowControllers[key],
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: list.length,
        itemBuilder: (context, idx) => _buildProductCard(list[idx]),
      ),
    );
  }

  Widget _buildHorizontalStores(List list) {
    return SizedBox(
      height: 180,
      child: ListView.builder(
        controller: _rowControllers['stores'],
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: list.length,
        itemBuilder: (context, idx) => Padding(padding: const EdgeInsets.only(right: 12), child: StoreCard(store: list[idx], type: currentType, onClick: (s) {})),
      ),
    );
  }

  Widget _buildHorizontalOffers(List list) {
    return SizedBox(
      height: 140,
      child: ListView.builder(
        controller: _rowControllers['offers'],
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: list.length,
        itemBuilder: (context, idx) => Padding(padding: const EdgeInsets.only(right: 12), child: DealCard(offer: list[idx], onClick: () {})),
      ),
    );
  }

  Widget _buildProductCard(Map<String, dynamic> item) {
    final cart = Provider.of<CartContext>(context);
    final wishlist = Provider.of<WishlistContext>(context);
    final String itemId = (item['_id'] ?? item['id'] ?? '').toString();

    return ModernProductCard(
      item: item,
      businessType: currentType,
      isInWishlist: wishlist.isInWishlist(itemId),
      quantity: cart.getItemQuantity(itemId),
      onTap: () => Navigator.pushNamed(context, '/product/$itemId', arguments: {'product': item}),
      onToggleWishlist: () => wishlist.toggleWishlist(itemId),
      onAdd: () => _handleAddToCart(item),
      onIncrement: () => cart.incrementItem(itemId),
      onDecrement: () => cart.decrementItem(itemId),
    );
  }

  Widget _buildAddBtn(Map<String, dynamic> item, int qty) {
    final cart = Provider.of<CartContext>(context, listen: false);
    final productId = (item['_id'] ?? item['id']).toString();

    if (qty > 0) {
      return Container(
        height: 28, decoration: BoxDecoration(color: Colors.blue, borderRadius: BorderRadius.circular(8)),
        child: Row(
          children: [
            GestureDetector(
              onTap: () => cart.decrementItem(productId), 
              child: const Padding(padding: EdgeInsets.symmetric(horizontal: 6), child: Icon(Icons.remove, size: 12, color: Colors.white))
            ),
            Text("$qty", style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
            GestureDetector(
              onTap: () => cart.incrementItem(productId), 
              child: const Padding(padding: EdgeInsets.symmetric(horizontal: 6), child: Icon(Icons.add, size: 12, color: Colors.white))
            ),
          ],
        ),
      );
    }
    return GestureDetector(
      onTap: () => _handleAddToCart(item),
      child: Container(width: 28, height: 28, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.blue, width: 1.5)), child: const Icon(Icons.add, size: 16, color: Colors.blue)),
    );
  }

  Widget _buildFocusedView() {
    return Column(
      children: [
        const SizedBox(height: 16),
        if (viewMode == "image")
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: 12, crossAxisSpacing: 10, childAspectRatio: 0.55),
            itemCount: focusedCategoryItems.length,
            itemBuilder: (context, idx) => _buildProductCard(focusedCategoryItems[idx]),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: focusedCategoryItems.length,
            itemBuilder: (context, idx) => _buildProductListTile(focusedCategoryItems[idx]),
          ),
        if (focusedCategoryLoading) const Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator(color: Colors.orange)),
      ],
    );
  }

  Widget _buildProductListTile(Map<String, dynamic> item) {
    final cart = Provider.of<CartContext>(context);
    final qty = cart.getItemQuantity(item['_id']);
    final price = item['totalPrice'] ?? item['price'] ?? 0;
    final String itemId = (item['_id'] ?? item['id'] ?? '').toString();

    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, '/product/$itemId', arguments: {'productId': itemId}),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Colors.grey.shade100),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4)],
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: ImageUtils.buildImage(item['photos']?[0], height: 60, width: 60, fit: BoxFit.cover),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item['name'] ?? "", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13), maxLines: 1),
                  const SizedBox(height: 4),
                  Text("₹$price", style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.orange, fontSize: 14)),
                ],
              ),
            ),
            _buildAddBtn(item, qty),
          ],
        ),
      ),
    );
  }

  void _handleAddToCart(Map<String, dynamic> item) async {
    final cartCtx = context.read<CartContext>();
    final itemId = (item['_id'] ?? item['id']).toString();
    final price = double.tryParse((item['salePrice'] ?? item['totalPrice'] ?? item['price'] ?? 0).toString()) ?? 0.0;

    // Resolve Business ID safely
    String businessId = '';
    final dynamic bId = item['businessId'] ?? item['restaurantId'];
    if (bId is Map) {
      businessId = (bId['_id'] ?? bId['id'] ?? '').toString();
    } else {
      businessId = (bId ?? '').toString();
    }

    await cartCtx.addToCart(
      restaurantId: businessId,
      restaurantName: item['businessName'] ?? item['restaurantName'] ?? "Store",
      items: [{
        'itemId': itemId, 
        'name': item['name'], 
        'price': price, 
        'totalPrice': price, 
        'quantity': 1,
        'unitPrice': price,
        'photos': item['photos'] ?? (item['image'] != null ? [item['image']] : []),
      }],
      serviceType: item['orderType'] ?? "delivery",
      paymentModes: (item['paymentModesAccepted'] as List?)?.cast<String>() ?? [],
      businessType: currentType,
      pincode: item['pincode'] ?? "",
      country: item['restaurantCountry'] ?? "India",
      itemDetails: item,
    );
    Fluttertoast.showToast(msg: "Added to cart!");
  }
}
