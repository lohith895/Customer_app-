import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../api/api.dart';
import '../context/cart_context.dart';
import '../context/auth_context.dart';
import '../widgets/mobile_bottom_nav.dart';
import '../utils/image_utils.dart';

class Toast {
  static void error(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), backgroundColor: Colors.red));
  }
  static void info(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), backgroundColor: Colors.blue));
  }
  static void success(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), backgroundColor: Colors.green));
  }
}

class VoiceSearchBar extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChange;
  final bool listening;
  final VoidCallback startListening;

  const VoiceSearchBar({
    super.key,
    required this.value,
    required this.onChange,
    required this.listening,
    required this.startListening,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.blueGrey[200] ?? const Color(0xFFE2E8F0)),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          TextField(
            onChanged: onChange,
            controller: TextEditingController.fromValue(
              TextEditingValue(
                text: value,
                selection: TextSelection.collapsed(offset: value.length),
              )
            ),
            decoration: const InputDecoration(
              hintText: "Search for stores or products",
              hintStyle: TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
              prefixIcon: Icon(Icons.search, size: 16, color: Color(0xFF94A3B8)),
              contentPadding: EdgeInsets.symmetric(horizontal: 44, vertical: 14),
              border: InputBorder.none,
            ),
            style: const TextStyle(fontSize: 14, color: Color(0xFF0F172A)),
          ),
          if (listening)
            Positioned(
              right: 8,
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: Colors.red[100],
                  shape: BoxShape.circle,
                ),
                // Simulate animation here or use a package
              ),
            ),
          Positioned(
            right: 8,
            child: GestureDetector(
              onTap: startListening,
              child: Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  color: Color(0xFFF1F5F9), // slate-100
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Icon(
                    Icons.mic,
                    size: 16,
                    color: listening ? Colors.redAccent : const Color(0xFF64748B),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SearchTypeSwitch extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChange;

  const SearchTypeSwitch({super.key, required this.value, required this.onChange});

  @override
  Widget build(BuildContext context) {
    final options = [
      {'key': 'products', 'label': 'Products'},
      {'key': 'business', 'label': 'Stores'}
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFEEF2F7),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: options.map((option) {
          final active = value == option['key'];
          return Expanded(
            child: GestureDetector(
              onTap: () => onChange(option['key']!),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                height: 40,
                decoration: BoxDecoration(
                  color: active ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: active ? [const BoxShadow(color: Color(0x0a000000), blurRadius: 4, offset: Offset(0, 1))] : [],
                ),
                alignment: Alignment.center,
                child: Text(
                  option['label']!,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: active ? const Color(0xFF0F172A) : const Color(0xFF64748B),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class ProductResultCard extends StatelessWidget {
  final Map<String, dynamic> item;
  final dynamic cartItem;
  final bool isUpdating;
  final Function(Map<String, dynamic>) onAddToCart;
  final Function(String) onIncrement;
  final Function(String) onDecrement;
  final Function(dynamic) onRestaurantClick;
  final int selectedQuantity;
  final Function(String, int) onQuantitySelect;
  final String Function(num, int, String) calculatePrice;
  final String Function(int, String) getQuantityLabel;

  const ProductResultCard({
    super.key,
    required this.item,
    this.cartItem,
    required this.isUpdating,
    required this.onAddToCart,
    required this.onIncrement,
    required this.onDecrement,
    required this.onRestaurantClick,
    required this.selectedQuantity,
    required this.onQuantitySelect,
    required this.calculatePrice,
    required this.getQuantityLabel,
  });

  @override
  Widget build(BuildContext context) {
    final bool isLoose = item['loose'] == true;
    final num basePrice = item['price'] ?? 0;
    final String unit = item['unit'] ?? 'unit';
    final String name = item['name'] ?? '';
    final String itemId = item['_id'] ?? item['id'] ?? '';
    final bool inStock = item['inStock'] ?? true;
    final String? image = item['image'] ?? (item['photos'] != null && item['photos'].isNotEmpty ? item['photos'][0] : null);

    final displayPrice = isLoose
        ? cartItem != null
            ? (cartItem['totalPrice'] ?? 0).toDouble()
            : double.tryParse(calculatePrice(basePrice, selectedQuantity, unit)) ?? 0.0
        : (basePrice).toDouble();

    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, '/product/$itemId', arguments: {'productId': itemId}),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: const [BoxShadow(color: Color(0x0D0F172A), blurRadius: 20, offset: Offset(0, 6))],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
          Container(
            height: 128,
            color: const Color(0xFFF6F7FB),
            child: Stack(
              children: [
                if (image != null)
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Center(
                      child: ImageUtils.buildImage(image, fit: BoxFit.contain),
                    ),
                  )
                else
                  Center(child: Text(name, style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)))),
                
                Positioned(
                  bottom: 12,
                  right: 12,
                  child: cartItem != null
                      ? Container(
                          height: 32,
                          decoration: BoxDecoration(
                            color: const Color(0xFF1976F3),
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: const [BoxShadow(color: Color(0x381976F3), blurRadius: 14, offset: Offset(0, 6))],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              GestureDetector(
                                onTap: isUpdating ? null : () => onDecrement(itemId),
                                child: Opacity(
                                  opacity: isUpdating ? 0.5 : 1.0,
                                  child: const SizedBox(
                                    width: 32, height: 32, child: Icon(Icons.remove, size: 14, color: Colors.white),
                                  ),
                                ),
                              ),
                              Container(
                                constraints: const BoxConstraints(minWidth: 18),
                                alignment: Alignment.center,
                                child: Text('${cartItem['quantity']}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white)),
                              ),
                              GestureDetector(
                                onTap: isUpdating ? null : () => onIncrement(itemId),
                                child: Opacity(
                                  opacity: isUpdating ? 0.5 : 1.0,
                                  child: const SizedBox(
                                    width: 32, height: 32, child: Icon(Icons.add, size: 14, color: Colors.white),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      : GestureDetector(
                          onTap: (!inStock || isUpdating) ? null : () => onAddToCart(item),
                          child: Opacity(
                            opacity: (!inStock || isUpdating) ? 0.5 : 1.0,
                            child: Container(
                              width: 32, height: 32,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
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
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 34,
                  child: Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, height: 1.35, color: Color(0xFF0F172A)),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Rs.${displayPrice.toStringAsFixed(displayPrice % 1 == 0 ? 0 : 2)}',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
                ),
                if (isLoose)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'per ${unit == "liter" ? "liter" : "kg"}',
                      style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                    ),
                  ),
                if (isLoose && cartItem == null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Container(
                      height: 32,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                          value: selectedQuantity,
                          isExpanded: true,
                          iconSize: 16,
                          style: const TextStyle(fontSize: 11, color: Color(0xFF475569)),
                          onChanged: (val) {
                            if (val != null) onQuantitySelect(itemId, val);
                          },
                          items: [100, 150, 250, 300, 500, 750, 1000].map((int value) {
                            return DropdownMenuItem<int>(
                              value: value,
                              child: Text(getQuantityLabel(value, unit)),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ),
                if (item['businessName'] != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: GestureDetector(
                      onTap: () => onRestaurantClick(item),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          item['businessName'] ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: Color(0xFF64748B)),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
    );
  }
}

class BusinessResultCard extends StatelessWidget {
  final dynamic result;
  final Function(dynamic) onClick;

  const BusinessResultCard({super.key, required this.result, required this.onClick});

  @override
  Widget build(BuildContext context) {
    final addressText = result['address'] != null
        ? (result['address']!['fullAddress'] ?? 
          '${result['address']!['streetAddress'] ?? ''} ${result['address']!['city'] ?? ''} ${result['address']!['state'] ?? ''}'.trim())
        : "Address not available";

    return GestureDetector(
      onTap: () => onClick(result),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: const [BoxShadow(color: Color(0x0D0F172A), blurRadius: 24, offset: Offset(0, 8))],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            Container(
              height: 112,
              color: const Color(0xFFF1F5F9),
              child: result['image'] != null
                  ? ImageUtils.buildImage(result['image']!, width: double.infinity, fit: BoxFit.cover)
                  : const Center(child: Icon(Icons.store, size: 32, color: Color(0xFF94A3B8))),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              result['name'] ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF0F172A)),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                result['serviceType'] == "both" ? "PICKUP & DELIVERY" : (result['serviceType'] ?? "STORE").toUpperCase(),
                                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: result['online'] == true ? const Color(0xFFECFDF5) : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          result['online'] == true ? "Open" : "Closed",
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: result['online'] == true ? const Color(0xFF047857) : const Color(0xFF64748B),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: Icon(Icons.location_on, size: 16, color: Color(0xFF64748B)),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          addressText.isNotEmpty ? addressText : "Address not available",
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, height: 1.6, color: Color(0xFF64748B)),
                        ),
                      ),
                    ],
                  ),
                  if (result['operatingHours'] != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Row(
                        children: [
                          const Icon(Icons.access_time, size: 16, color: Color(0xFF94A3B8)),
                          const SizedBox(width: 8),
                          Text(
                            '${result['operatingHours']!['openTime']} - ${result['operatingHours']!['closeTime']}',
                            style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PopularProducts extends StatelessWidget {
  final List<dynamic> items;
  final Function(String) onPick;
  final bool loading;

  const PopularProducts({super.key, required this.items, required this.onPick, required this.loading});

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 40),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        alignment: Alignment.center,
        child: const Text("Loading popular items...", style: TextStyle(fontSize: 14, color: Color(0xFF94A3B8))),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [BoxShadow(color: Color(0x0D0F172A), blurRadius: 24, offset: Offset(0, 8))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Popular Products", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF0F172A))),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.65,
            ),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              final String name = item['name'] ?? '';
              final String? image = item['image'] ?? (item['photos'] != null && item['photos'].isNotEmpty ? item['photos'][0] : null);

              return GestureDetector(
                onTap: () => onPick(name),
                child: Column(
                  children: [
                    Container(
                      height: 64, width: 64,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: image != null
                          ? ImageUtils.buildImage(image, fit: BoxFit.cover)
                          : Center(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: Text(name, textAlign: TextAlign.center, style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8))))),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      name,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, height: 1.45, color: Color(0xFF334155)),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class MobileSearchPage extends StatefulWidget {
  const MobileSearchPage({super.key});

  @override
  State<MobileSearchPage> createState() => _MobileSearchPageState();
}

class _MobileSearchPageState extends State<MobileSearchPage> {
  String searchQuery = "";
  String searchType = "products";
  List<dynamic> searchResults = [];
  List<dynamic> popularItems = [];
  bool isLoading = false;
  bool popularLoading = true;
  bool showRestaurantModal = false;
  Map<String, dynamic>? pendingAddItem;
  Map<String, bool> updatingItems = {};
  Map<String, int> selectedQuantities = {};
  bool isResettingCart = false;
  bool isListening = false;

  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    _fetchPopularItems();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }

  void _startListening() {
    // Mock for SpeechRecognition in Flutter
    // You would typically use the speech_to_text package here
    Toast.info(context, "Voice search requires a plugin in Flutter (like speech_to_text)");
  }

  String _calculatePrice(num basePrice, int quantity, String unit) {
    // Check if the item is loose (grocery) vs regular (restaurant/packaged)
    // If it's a regular item, quantity is usually 1, 2, 3...
    // If it's loose, quantity is grams (100, 250, 500...)
    if (quantity >= 100) {
      return ((basePrice * quantity) / 1000).toStringAsFixed(2);
    }
    return (basePrice * quantity).toStringAsFixed(2);
  }

  String _getQuantityLabel(int value, String unit) {
    return unit == 'ltr' ? '$value ml' : '$value g';
  }

  Future<void> _fetchPopularItems() async {
    setState(() => popularLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedLocation = prefs.getString("userLocation");
      
      Map<String, String> params = { 'query': 'a', 'type': 'products' };
      if (savedLocation != null) {
        final decoded = jsonDecode(savedLocation);
        params['lat'] = decoded['coordinates']['lat'].toString();
        params['lng'] = decoded['coordinates']['lng'].toString();
      }

      final res = await Api.get("/api/search?${params.entries.map((e) => '${e.key}=${Uri.encodeComponent(e.value)}').join('&')}");
      
      if (res != null) {
        final List allItems = res['results'] ?? [];
        final products = allItems.where((item) => item['type'] != 'business').toList();
        products.shuffle(Random());
        setState(() {
          popularItems = products.take(8).toList();
        });
        _initializeQuantities(popularItems);
      }
    } catch (e) {
      debugPrint("Failed to fetch popular items: $e");
      if (mounted) Toast.error(context, "Unable to load popular items");
    } finally {
      if (mounted) setState(() => popularLoading = false);
    }
  }

  Future<void> _performSearch(String query) async {
    if (query.trim().isEmpty) {
      setState(() => searchResults = []);
      return;
    }

    setState(() => isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedLocation = prefs.getString("userLocation");
      
      Map<String, String> params = { 'query': query, 'type': searchType };
      if (savedLocation != null) {
        final decoded = jsonDecode(savedLocation);
        params['lat'] = decoded['coordinates']['lat'].toString();
        params['lng'] = decoded['coordinates']['lng'].toString();
      }

      final res = await Api.get("/api/search?${params.entries.map((e) => '${e.key}=${Uri.encodeComponent(e.value)}').join('&')}");

      if (res != null) {
        final List results = res['results'] ?? [];
        setState(() {
          searchResults = results;
          if (searchType != 'business') {
            _initializeQuantities(searchResults);
          }
        });
      }
    } catch (e) {
      debugPrint("Search error: $e");
      if (mounted) Toast.error(context, "Failed to perform search");
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  void _onSearchQueryChanged(String val) {
    setState(() {
      searchQuery = val;
    });

    if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();
    
    if (searchQuery.trim().isNotEmpty) {
      _debounceTimer = Timer(const Duration(milliseconds: 500), () {
        _performSearch(searchQuery);
      });
    } else {
      setState(() => searchResults = []);
    }
  }

  void _onSearchTypeChanged(String val) {
    setState(() {
      searchType = val;
    });
    if (searchQuery.trim().isNotEmpty) {
      _performSearch(searchQuery);
    }
  }

  void _initializeQuantities(List<dynamic> items) {
    Map<String, int> initial = {};
    for (var item in items) {
      final String id = item['_id'] ?? item['id'] ?? '';
      if (item['loose'] == true) initial[id] = 100;
    }
    setState(() {
      selectedQuantities.addAll(initial);
    });
  }

  dynamic _getCartItem(String itemId, CartContext cartCtx) {
    if (cartCtx.carts.isEmpty) return null;
    final cart = cartCtx.carts[0];
    final cartList = (cart is Map && cart['items'] is List) ? (cart['items'] as List) : null;
    if (cartList == null) return null;
    
    try {
      return cartList.firstWhere((item) => item['itemId'] == itemId || item['itemId'] == itemId.toString(), orElse: () => null);
    } catch (e) {
      return null;
    }
  }

  Future<void> _handleAddToCart(Map<String, dynamic> item, AuthContext authCtx, CartContext cartCtx) async {
    if (!authCtx.isAuthenticated) {
      Toast.error(context, "Please login to add items to cart");
      return;
    }

    final bool inStock = item['inStock'] ?? true;
    final String itemId = (item['_id'] ?? item['id'] ?? '').toString();
    
    // Resolve Business ID safely
    String businessId = '';
    final dynamic bId = item['businessId'] ?? item['restaurantId'];
    if (bId is Map) {
      businessId = (bId['_id'] ?? bId['id'] ?? '').toString();
    } else {
      businessId = (bId ?? '').toString();
    }

    final String businessName = (item['businessName'] ?? item['restaurantName'] ?? 'Store').toString();

    if (!inStock) {
      Toast.error(context, "This item is out of stock");
      return;
    }

    if (cartCtx.isInCart(itemId)) return;

    if (!isResettingCart && cartCtx.restaurantId != null && cartCtx.restaurantId != businessId) {
      setState(() {
        pendingAddItem = item;
        showRestaurantModal = true;
      });
      return;
    }

    final int selectedQuantity = item['loose'] == true ? selectedQuantities[itemId] ?? 100 : 1;

    final result = await cartCtx.addToCart(
      productId: itemId,
      restaurantId: businessId,
      restaurantName: businessName,
      quantity: item['loose'] == true ? 1 : selectedQuantity,
      looseQuantity: item['loose'] == true ? selectedQuantity.toDouble() : null,
      itemDetails: item,
    );

    if (!mounted) return;
    if (result['success'] != true) {
      Toast.error(context, result['message'] ?? "Failed to add to cart");
    } else {
      Toast.success(context, "Item added to cart");
      setState(() => isResettingCart = false);
    }
  }

  Future<void> _handleQuantityChange(String itemId, int change, CartContext cartCtx) async {
    if (cartCtx.carts.isEmpty) {
      Toast.error(context, "Cart not loaded yet");
      return;
    }

    setState(() => updatingItems[itemId] = true);

    try {
      final item = _getCartItem(itemId, cartCtx);
      if (item == null) {
        Toast.info(context, "Item not in cart");
        return;
      }

      final newQuantity = (item['quantity'] as int) + change;
      if (newQuantity < 1) {
        await cartCtx.removeLineItem(item['_id']);
        return;
      }

      await cartCtx.updateQuantity(item['_id'], newQuantity);
    } finally {
      if (mounted) setState(() => updatingItems[itemId] = false);
    }
  }

  Future<void> _handleRestaurantModalResponse(bool resetCart, CartContext cartCtx, AuthContext authCtx) async {
    if (resetCart) {
      try {
        setState(() {
          isResettingCart = true;
          showRestaurantModal = false;
        });
        final itemToAdd = pendingAddItem;
        setState(() => pendingAddItem = null);

        await cartCtx.clearCart();

        if (itemToAdd != null) {
          await _handleAddToCart(itemToAdd, authCtx, cartCtx);
        }
      } catch (e) {
        if (mounted) Toast.error(context, "Failed to reset cart");
        if (mounted) {
          setState(() {
            isResettingCart = false;
            showRestaurantModal = true;
          });
        }
      }
    } else {
      setState(() {
        showRestaurantModal = false;
        pendingAddItem = null;
      });
    }
  }

  void _handleRestaurantClick(dynamic restaurant) {
    String category = restaurant['category']?.toLowerCase() ?? "restaurant";
    String id = restaurant['_id'] ?? restaurant['id'] ?? '';
    Navigator.pushNamed(context, '/$category/$id', arguments: {'restaurant': restaurant});
  }

  @override
  Widget build(BuildContext context) {
    final cartCtx = context.watch<CartContext>();
    final authCtx = context.watch<AuthContext>();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      bottomNavigationBar: const MobileBottomNav(),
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
                  // Header
                  Container(
                    color: Colors.white.withValues(alpha: 0.95),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    height: 48,
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: () {
                            if (Navigator.of(context).canPop()) {
                              Navigator.of(context).pop();
                            } else {
                              Navigator.pushReplacementNamed(context, '/');
                            }
                          },
                          child: Container(
                            width: 32, height: 32,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: const Icon(Icons.arrow_back, size: 16, color: Color(0xFF475569)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Text("Search", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF0F172A))),
                      ],
                    ),
                  ),
                  
                  // Form / Search area
                  Expanded(
                    child: CustomScrollView(
                      slivers: [
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(24),
                                boxShadow: const [BoxShadow(color: Color(0x0D0F172A), blurRadius: 24, offset: Offset(0, 8))],
                              ),
                              child: Column(
                                children: [
                                  VoiceSearchBar(
                                    value: searchQuery,
                                    onChange: _onSearchQueryChanged,
                                    listening: isListening,
                                    startListening: _startListening,
                                  ),
                                  const SizedBox(height: 12),
                                  SearchTypeSwitch(value: searchType, onChange: _onSearchTypeChanged),
                                ],
                              ),
                            ),
                          ),
                        ),

                        if (searchQuery.isNotEmpty) ...[
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    searchType == "products" ? "Matching Products" : "Matching Stores",
                                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF0F172A)),
                                  ),
                                  Text(
                                    isLoading ? "Searching..." : "${searchResults.length} result${searchResults.length == 1 ? '' : 's'}",
                                    style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (isLoading)
                            const SliverToBoxAdapter(
                              child: Padding(
                                padding: EdgeInsets.symmetric(vertical: 40),
                                child: Center(child: CircularProgressIndicator(color: Color(0xFF334155))),
                              ),
                            )
                          else if (searchResults.isEmpty)
                            SliverToBoxAdapter(
                              child: Container(
                                padding: const EdgeInsets.symmetric(vertical: 80),
                                alignment: Alignment.center,
                                child: Column(
                                  children: [
                                    Icon(Icons.search_off_rounded, size: 48, color: Colors.blueGrey[100]),
                                    const SizedBox(height: 16),
                                    const Text("No matches found", style: TextStyle(color: Color(0xFF94A3B8))),
                                  ],
                                ),
                              ),
                            )
                          else
                            SliverPadding(
                              padding: const EdgeInsets.fromLTRB(12, 0, 12, 96),
                              sliver: SliverList(
                                delegate: SliverChildBuilderDelegate(
                                  (context, index) {
                                    final item = searchResults[index];
                                    final String itemId = (item['_id'] ?? item['id'] ?? '').toString();
                                    
                                    if (searchType == "products") {
                                      return Padding(
                                        padding: const EdgeInsets.only(bottom: 12),
                                        child: ProductResultCard(
                                          item: item,
                                          cartItem: _getCartItem(itemId, cartCtx),
                                          isUpdating: updatingItems[itemId] == true,
                                          onAddToCart: (i) => _handleAddToCart(i, authCtx, cartCtx),
                                          onIncrement: (id) => _handleQuantityChange(id, 1, cartCtx),
                                          onDecrement: (id) => _handleQuantityChange(id, -1, cartCtx),
                                          onRestaurantClick: _handleRestaurantClick,
                                          selectedQuantity: selectedQuantities[itemId] ?? 100,
                                          onQuantitySelect: (id, q) => setState(() => selectedQuantities[id] = q),
                                          calculatePrice: _calculatePrice,
                                          getQuantityLabel: _getQuantityLabel,
                                        ),
                                      );
                                    } else {
                                      return Padding(
                                        padding: const EdgeInsets.only(bottom: 12),
                                        child: BusinessResultCard(
                                          result: item,
                                          onClick: _handleRestaurantClick,
                                        ),
                                      );
                                    }
                                  },
                                  childCount: searchResults.length,
                                ),
                              ),
                            ),
                        ] else ...[
                          SliverToBoxAdapter(
                            child: PopularProducts(
                              items: popularItems,
                              loading: popularLoading,
                              onPick: (name) {
                                setState(() => searchQuery = name);
                                _performSearch(name);
                              },
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),

              if (showRestaurantModal)
                Container(
                  color: Colors.black.withValues(alpha: 0.6),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(28),
                          boxShadow: const [BoxShadow(color: Color(0x3D0F172A), blurRadius: 60, offset: Offset(0, 20))],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text("Items already in cart", style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Color(0xFF0F172A))),
                            const SizedBox(height: 12),
                            const Text(
                              "Your cart contains items from another restaurant. Reset the cart to add this item?",
                              style: TextStyle(fontSize: 14, height: 1.7, color: Color(0xFF64748B)),
                            ),
                            const SizedBox(height: 24),
                            Row(
                              children: [
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () => _handleRestaurantModalResponse(false, cartCtx, authCtx),
                                    child: Container(
                                      height: 44,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(color: const Color(0xFFE2E8F0)),
                                      ),
                                      child: const Text("Cancel", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF334155))),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () => _handleRestaurantModalResponse(true, cartCtx, authCtx),
                                    child: Container(
                                      height: 44,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF1976F3),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Text("Reset Cart", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white)),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
