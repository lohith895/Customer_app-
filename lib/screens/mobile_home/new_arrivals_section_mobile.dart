import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../api/api.dart';
import '../../context/cart_context.dart';
import '../../context/wishlist_context.dart';
import '../../utils/image_utils.dart';
import '../../utils/nav_utils.dart';
import '../mobile_collection_products_page.dart';

// ── Configuration ─────────────────────────────────────────────────────────
const int newArrivalsCacheTtlMs = 300000; // 5 * 60 * 1000
final Map<String, Map<String, dynamic>> newArrivalsCache = {};

List<dynamic>? getNewArrivalsCached(String? category) {
  final key = category ?? "all";
  final e = newArrivalsCache[key];
  if (e == null || DateTime.now().millisecondsSinceEpoch - (e['ts'] as int) > newArrivalsCacheTtlMs) return null;
  return e['data'] as List<dynamic>;
}

void setNewArrivalsCached(String? category, List<dynamic> data) {
  final key = category ?? "all";
  newArrivalsCache[key] = {'data': data, 'ts': DateTime.now().millisecondsSinceEpoch};
}

const List<Map<String, String?>> categoriesList = [
  {"label": "All", "value": null},
  {"label": "Food", "value": "restaurant"},
  {"label": "Grocery", "value": "grocery"},
  {"label": "Medicines", "value": "pharmacy"},
];

const List<String> usMatches = ["us", "usa", "u.s.", "u.s.a", "america", "american", "united states", "united states of america"];

// ── Helpers ───────────────────────────────────────────────────────────────
final RegExp _usCountryRegExp = RegExp(r'\bunited states\b|\busa\b|\bu\.s\.a\b|\bu\.s\b|\bus\b|\bamerican\b|\bamerica\b');

bool isUSCountry(String? value) {
  final n = (value ?? "").trim().toLowerCase();
  if (n.isEmpty) return false;
  if (usMatches.contains(n)) return true;
  return _usCountryRegExp.hasMatch(n);
}

String resolveCountryFromCartAtRender(Map<String, dynamic> item, List<dynamic> carts) {
  final itemStoreId = (item['businessId'] ?? item['restaurantId'] ?? "").toString().trim();
  final itemStoreName = (item['businessName'] ?? item['restaurantName'] ?? "").toString().trim().toLowerCase();
  final itemId = (item['_id'] ?? item['id'] ?? "").toString();

  for (var cart in carts) {
    if (cart is! Map) continue;
    
    final cartItems = cart['items'] as List?;
    final hasItem = cartItems != null && cartItems.any((ci) => ci is Map && (ci['itemId'] ?? "").toString() == itemId);
    
    // Safer extraction of store ID
    String cartStoreId = "";
    final rId = cart['restaurantId'];
    if (rId is Map) {
      cartStoreId = (rId['_id'] ?? rId['id'] ?? "").toString();
    } else if (rId != null) {
      cartStoreId = rId.toString();
    }
    
    if (cartStoreId.isEmpty) {
      cartStoreId = (cart['businessId'] ?? "").toString();
    }
    
    if (cartStoreId.isEmpty) {
      final rest = cart['restaurant'];
      if (rest is Map) {
        cartStoreId = (rest['_id'] ?? rest['id'] ?? "").toString();
      }
    }
    
    cartStoreId = cartStoreId.trim();
    final cartStoreName = (cart['restaurantName'] ?? "").toString().trim().toLowerCase();

    if (hasItem || (itemStoreId.isNotEmpty && cartStoreId == itemStoreId) || (itemStoreName.isNotEmpty && cartStoreName == itemStoreName)) {
      if (cart['restaurantCountry'] != null) return cart['restaurantCountry'].toString();
      final rest = cart['restaurant'];
      if (rest is Map && rest['country'] != null) return rest['country'].toString();
      
      return (item['country'] ?? item['restaurantCountry'] ?? item['businessCountry'] ?? "India").toString();
    }
  }
  return (item['country'] ?? item['restaurantCountry'] ?? item['businessCountry'] ?? "India").toString();
}

String resolveCurrencyFromCartAtRender(Map<String, dynamic> item, List<dynamic> carts) {
  return isUSCountry(resolveCountryFromCartAtRender(item, carts)) ? "USD" : "INR";
}

bool? isStoreOpenByTime(Map<String, dynamic>? operatingHours) {
  if (operatingHours == null) return null;
  final openTime = operatingHours['openTime']?.toString();
  final closeTime = operatingHours['closeTime']?.toString();
  if (openTime == null || closeTime == null || openTime.isEmpty || closeTime.isEmpty) return null;

  final now = DateTime.now();
  final currentTime = now.hour * 60 + now.minute;

  final openParts = openTime.split(":").map((e) => int.tryParse(e) ?? 0).toList();
  final openTimeMinutes = openParts[0] * 60 + (openParts.length > 1 ? openParts[1] : 0);

  final closeParts = closeTime.split(":").map((e) => int.tryParse(e) ?? 0).toList();
  final closeTimeMinutes = closeParts[0] * 60 + (closeParts.length > 1 ? closeParts[1] : 0);

  if (closeTimeMinutes > openTimeMinutes) {
    return currentTime >= openTimeMinutes && currentTime < closeTimeMinutes;
  }
  return currentTime >= openTimeMinutes || currentTime < closeTimeMinutes;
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
void showLooseItemModal(BuildContext context, Map<String, dynamic> item, Function(double) onConfirm, {String currencySymbol = "₹"}) {
  final basePrice = double.tryParse((item['salePrice'] ?? item['totalPrice'] ?? item['price'] ?? "0").toString()) ?? 0.0;
  final customOptions = item['customQuantityOptions'] as List?;
  final options = customOptions != null && customOptions.isNotEmpty 
      ? (customOptions.map((e) => double.tryParse(e.toString()) ?? 0.0).where((e) => e > 0).toList()..sort())
      : [100.0, 250.0, 500.0, 750.0, 1000.0];
  double selected = options[0];

  showDialog(
    context: context,
    builder: (context) => StatefulBuilder(builder: (context, setState) {
      final calcPrice = calculateLoosePrice(basePrice, selected);
      return Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Container(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.scale, color: Colors.orange, size: 24),
                  const SizedBox(width: 12),
                  const Text("Select Quantity", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                  const Spacer(),
                  IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close, size: 20)),
                ],
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.grey[50], borderRadius: BorderRadius.circular(12)),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: ImageUtils.buildImage(item['image'] ?? (item['photos'] != null && item['photos'].isNotEmpty ? item['photos'][0] : ""), width: 50, height: 50, fit: BoxFit.cover),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item['name'] ?? "", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14), maxLines: 1, overflow: TextOverflow.ellipsis),
                          Text("Base: $currencySymbol$basePrice ${getUnitDisplay(item['unit'])}", style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Text("Choose quantity", style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: Colors.grey)),
              const SizedBox(height: 12),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    children: options.map((opt) {
                      final isSelected = selected == opt;
                      return GestureDetector(
                        onTap: () => setState(() => selected = opt),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            color: isSelected ? const Color(0xFFFFF7ED) : Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: isSelected ? Colors.orange : Colors.grey[200]!),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(getQuantityLabel(opt, item['unit']), style: TextStyle(fontWeight: FontWeight.w700, color: isSelected ? Colors.orange : Colors.black87)),
                              Text("$currencySymbol${calculateLoosePrice(basePrice, opt)}", style: const TextStyle(fontWeight: FontWeight.w900)),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: const Color(0xFFFFF7ED), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFFFEDD5))),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text("Total Price:", style: TextStyle(fontWeight: FontWeight.bold)),
                    Text("$currencySymbol$calcPrice", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: Colors.orange)),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    onConfirm(selected);
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 0),
                  child: const Text("Add to Cart", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Colors.white)),
                ),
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
    builder: (context) => Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56, height: 56,
              decoration: BoxDecoration(color: Colors.amber[100], shape: BoxShape.circle),
              child: Icon(Icons.warning_amber_rounded, color: Colors.amber[800], size: 32),
            ),
            const SizedBox(height: 20),
            const Text("Replace Cart Items?", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
            const SizedBox(height: 12),
            Text(
              'Your cart has items from "$existingStore". Replace with items from "$newStore"?',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[600], fontSize: 14),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.amber[50], borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.amber[100]!)),
              child: Row(
                children: [
                  Icon(Icons.info_outline, size: 16, color: Colors.amber[800]),
                  const SizedBox(width: 8),
                  const Expanded(child: Text("You can only order from one store at a time.", style: TextStyle(fontSize: 11, color: Color(0xFF92400E)))),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), padding: const EdgeInsets.symmetric(vertical: 14)),
                    child: const Text("Cancel", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () { Navigator.pop(context); onConfirm(); },
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), padding: const EdgeInsets.symmetric(vertical: 14), elevation: 0),
                    child: const Text("Reset", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                  ),
                ),
              ],
            )
          ],
        ),
      ),
    ),
  );
}

void showStoreClosedDialog(BuildContext context, {required String storeName, required VoidCallback onConfirm}) {
  showDialog(
    context: context,
    builder: (context) => Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56, height: 56,
              decoration: BoxDecoration(color: Colors.orange[100], shape: BoxShape.circle),
              child: Icon(Icons.access_time_filled, color: Colors.orange[800], size: 32),
            ),
            const SizedBox(height: 20),
            const Text("Store Currently Closed", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
            const SizedBox(height: 12),
            Text(
              '"$storeName" is currently closed. Your order will be processed when the store opens.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[600], fontSize: 14),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), padding: const EdgeInsets.symmetric(vertical: 14)),
                    child: const Text("Cancel", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () { Navigator.pop(context); onConfirm(); },
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), padding: const EdgeInsets.symmetric(vertical: 14), elevation: 0),
                    child: const Text("Add to Cart", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                  ),
                ),
              ],
            )
          ],
        ),
      ),
    ),
  );
}


// ── Product Card ──────────────────────────────────────────────────────────
class MobileNewArrivalsProductCard extends StatefulWidget {
  final Map<String, dynamic> item;
  final Function(Map<String, dynamic>, double?) onAddToCart;
  final Function(Map<String, dynamic>) onIncrement;
  final Function(Map<String, dynamic>) onDecrement;
  final bool Function(String) checkIsInCart;
  final int Function(String) getItemQuantity;
  final bool Function(String) isUpdating;
  final bool Function(String) isInWishlist;
  final Function(Map<String, dynamic>) toggleWishlist;
  final String? activeCategory;
  final List<dynamic> carts;

  const MobileNewArrivalsProductCard({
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
    this.activeCategory,
    required this.carts,
  });

  @override
  State<MobileNewArrivalsProductCard> createState() => _MobileNewArrivalsProductCardState();
}

class _MobileNewArrivalsProductCardState extends State<MobileNewArrivalsProductCard> {
  bool isAdding = false;

  String? get resolvedFoodType {
    final Map<String, dynamic> item = widget.item;
    final storeName = (item['businessName'] ?? item['restaurantName'] ?? item['supplierName'] ?? "").toString().toLowerCase();
    if (storeName.contains("pantul gari") || storeName.contains("srivari tiffins")) {
      return "veg";
    }
    return item['foodType']?.toString().toLowerCase();
  }

  bool get isRestaurantItem {
    final item = widget.item;
    final type = (item['businessType'] ?? item['type'] ?? item['category'] ?? "").toString().toLowerCase();
    return type == "restaurant" || type == "food" || type.contains("restaurant") || type.contains("food") || widget.activeCategory == "restaurant";
  }

  void triggerAdd(double? qty) async {
    setState(() => isAdding = true);
    final success = await widget.onAddToCart(widget.item, qty);
    if (mounted) {
      if (success == false) {
        setState(() => isAdding = false);
      } else {
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) setState(() => isAdding = false);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final String itemId = (item['_id'] ?? '').toString();
    final currentPrice = double.tryParse((item['salePrice'] ?? item['totalPrice'] ?? item['price'] ?? "0").toString()) ?? 0.0;
    final originalPrice = double.tryParse((item['totalPrice'] ?? "0").toString()) ?? 0.0;
    final imageUrl = ImageUtils.extractImageUrl(item);
    final isOutOfStock = item['stock'] == 0 || item['inStock'] == false;
    final isLoose = item['loose'] == true;
    final storeName = (item['businessName'] ?? item['restaurantName'] ?? item['supplierName'] ?? "Store").toString();

    bool inCart = widget.checkIsInCart(itemId);
    int quantity = widget.getItemQuantity(itemId);
    bool updating = widget.isUpdating(itemId);
    bool inWishlist = widget.isInWishlist(itemId);

    final itemCurrency = resolveCurrencyFromCartAtRender(item, widget.carts);
    final currencySymbol = itemCurrency == "USD" ? "\$" : "₹";

    return GestureDetector(
      onTap: () {
        debugPrint("Tapped on product ID: $itemId");
        NavUtils.pushNamedDebounced(context, '/product/$itemId', arguments: {'productId': itemId});
      },
      child: Container(
        width: 115,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE8ECF2)),
          boxShadow: [BoxShadow(color: const Color(0xFF0F172A).withValues(alpha: 0.06), blurRadius: 24, offset: const Offset(0, 8))]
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
                  ImageUtils.buildImage(
                    imageUrl,
                    fit: BoxFit.cover,
                    errorWidget: Container(color: Colors.grey.shade200),
                  ),

                  // Veg/Non-Veg Badge
                  if (isRestaurantItem && resolvedFoodType != null)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: resolvedFoodType == 'veg' ? Colors.green : Colors.red, width: 1),
                        ),
                        child: Icon(
                          Icons.circle,
                          size: 10,
                          color: resolvedFoodType == 'veg' ? Colors.green : Colors.red,
                        ),
                      ),
                    ),
                  
                  if (isOutOfStock)
                    Container(
                      color: Colors.white.withValues(alpha: 0.6), 
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4)]),
                          child: const Text("Out of Stock", style: TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: Colors.grey))
                        )
                      )
                    ),

                  // Wishlist button over image
                  Positioned(
                    right: 8,
                    top: 8,
                    child: GestureDetector(
                      onTap: () => widget.toggleWishlist(item),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: inWishlist ? const Color(0xFFF43F5E) : Colors.white.withValues(alpha: 0.95),
                          shape: BoxShape.circle,
                          boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4)]
                        ),
                        child: Icon(
                          inWishlist ? Icons.favorite : Icons.favorite_border,
                          size: 12,
                          color: inWishlist ? Colors.white : Colors.grey.shade400,
                        ),
                      ),
                    ),
                  ),

                  Positioned(
                    bottom: 4, right: 4,
                    child: (!isOutOfStock && !(inCart && quantity > 0 && !isRestaurantItem))
                      ? GestureDetector(
                          onTap: () {
                            if (isRestaurantItem) {
                              NavUtils.pushNamedDebounced(context, '/product/$itemId', arguments: {'productId': itemId});
                              return;
                            }
                            if (isLoose && !inCart) {
                              showLooseItemModal(context, item, (q) => triggerAdd(q), currencySymbol: currencySymbol);
                            } else if (inCart) {
                              widget.onIncrement(item);
                            } else {
                              triggerAdd(null);
                            }
                          },
                          child: Container(
                            height: 32, width: 32,
                            decoration: BoxDecoration(
                              color: Colors.white, 
                              borderRadius: BorderRadius.circular(8), 
                              border: Border.all(color: const Color(0xFF1976F3), width: 2),
                              boxShadow: [BoxShadow(color: const Color(0xFF1976F3).withValues(alpha: 0.1), blurRadius: 4)]
                            ),
                            child: isAdding 
                              ? const Padding(padding: EdgeInsets.all(8.0), child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF1976F3))) 
                              : const Icon(Icons.add, color: Color(0xFF1976F3), size: 18),
                          ),
                        )
                      : (!isOutOfStock && inCart && quantity > 0 && !isRestaurantItem)
                        ? Container(
                            height: 32,
                            decoration: BoxDecoration(
                              color: const Color(0xFF1976F3), 
                              borderRadius: BorderRadius.circular(8),
                              boxShadow: [BoxShadow(color: const Color(0xFF1976F3).withValues(alpha: 0.22), blurRadius: 14, offset: const Offset(0, 6))]
                            ),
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
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item['name'] ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF2E3432))),
                  Text(storeName, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 9, color: Colors.grey.shade400)),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text("$currencySymbol${currentPrice.toStringAsFixed(0)}", style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: Color(0xFF1F2937))),
                      if (originalPrice > currentPrice)
                        Padding(
                          padding: const EdgeInsets.only(left: 4),
                          child: Text("$currencySymbol${originalPrice.toStringAsFixed(0)}", style: const TextStyle(fontSize: 10, color: Colors.grey, decoration: TextDecoration.lineThrough)),
                        ),
                      if (isLoose) ...[
                        const Spacer(),
                        Text(getUnitDisplay(item['unit']), style: const TextStyle(fontSize: 9, color: Colors.grey, fontWeight: FontWeight.w600)),
                      ]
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

// ── Main Section Component ──────────────────────────────────────────────────
class NewArrivalsSectionMobile extends StatefulWidget {
  const NewArrivalsSectionMobile({super.key});

  @override
  State<NewArrivalsSectionMobile> createState() => _NewArrivalsSectionMobileState();
}

class _NewArrivalsSectionMobileState extends State<NewArrivalsSectionMobile> {
  List<dynamic> items = [];
  bool loading = true;
  String? error;
  String? activeCategory;
  Map<String, bool> updatingQuantity = {};
  
  final ScrollController _scrollController = ScrollController();
  @override
  void initState() {
    super.initState();
    _fetchItems();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _fetchItems([String? category]) async {
    if (mounted) setState(() { loading = true; error = null; });
    
    final catToFetch = category ?? activeCategory;
    final cached = getNewArrivalsCached(catToFetch);
    if (cached != null) {
      if (mounted) setState(() { items = cached; loading = false; });
      return;
    }

    try {
      final endpoint = catToFetch != null 
          ? '/api/products/new-arrivals?limit=100&category=$catToFetch' 
          : '/api/products/new-arrivals?limit=100';
          
      debugPrint("🛒 Fetching New Arrivals: $endpoint");
      final res = await Api.get(endpoint);
      
      if (res != null) {
        debugPrint("✅ New Arrivals Response received");
        final data = (res is Map && res['data'] != null) ? res['data'] : res;
        
        List<dynamic> fetchedItems = [];
        if (data is List) {
          fetchedItems = data.whereType<Map>().toList();
        } else if (data is Map && data['items'] is List) {
          fetchedItems = (data['items'] as List).whereType<Map>().toList();
        } else if (res is Map && res['items'] is List) {
          fetchedItems = (res['items'] as List).whereType<Map>().toList();
        }

        debugPrint("📦 Parsed ${fetchedItems.length} new arrival items for category: $catToFetch");
        
        if (catToFetch != null) {
          setNewArrivalsCached(catToFetch, fetchedItems);
        }
        
        if (mounted) {
          setState(() {
            items = fetchedItems;
            loading = false;
          });
        }
      } else {
        debugPrint("⚠️ New Arrivals Response was null");
        if (mounted) setState(() { items = []; loading = false; });
      }
    } catch (e, stack) {
      debugPrint("❌ New Arrivals Error: $e");
      debugPrint(stack.toString());
      if (mounted) setState(() { error = "Failed to load new arrivals"; loading = false; });
    }
  }

  void handleCategorySelect(String? category) {
    if (activeCategory == category) return;
    setState(() => activeCategory = category);
    _fetchItems(category);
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

  // ── Cart Methods ──
  Map<String, dynamic>? getCartItem(String itemId) {
    final cartCtx = context.read<CartContext>();
    if (cartCtx.carts.isEmpty) return null;
    final cart = cartCtx.carts[0];
    final items = cart['items'] as List?;
    if (items == null) return null;
    final found = items.firstWhere(
      (ci) => ci is Map && ci['itemId'].toString() == itemId,
      orElse: () => null,
    );
    return found != null ? Map<String, dynamic>.from(found) : null;
  }

  bool checkIsInCart(String id) {
    final ci = getCartItem(id);
    if (ci == null) return false;
    final qty = int.tryParse(ci['quantity'].toString()) ?? 0;
    return qty > 0;
  }

  int getItemQuantity(String id) {
    final ci = getCartItem(id);
    if (ci == null) return 0;
    return int.tryParse(ci['quantity'].toString()) ?? 0;
  }

  String? getCartItemIdForProduct(String id) {
    final ci = getCartItem(id);
    return ci != null ? (ci['cartItemId'] ?? ci['_id'])?.toString() : null;
  }

  bool isInWishlist(String id) {
    return context.read<WishlistContext>().isInWishlist(id);
  }

  void toggleWishlist(Map<String, dynamic> item) {
    final String id = (item['_id'] ?? '').toString();
    if (id.isEmpty) return;
    context.read<WishlistContext>().toggleWishlist(id.toString());
  }

  Map<String, dynamic> buildCartItem(Map<String, dynamic> item, {int quantity = 1, double? looseQuantity}) {
    final carts = context.read<CartContext>().carts;
    final displayPrice = double.tryParse((item['totalPrice'] ?? item['price'] ?? item['salePrice'] ?? item['mrp'] ?? "0").toString()) ?? 0.0;
    final photos = item['photos'] is List ? (item['photos'] as List).whereType<String>().toList() : (item['image'] != null ? [item['image'].toString()] : <String>[]);
    final country = resolveCountryFromCartAtRender(item, carts);
    final currency = resolveCurrencyFromCartAtRender(item, carts);

    if (item['loose'] == true && looseQuantity != null) {
      return {
        'itemId': item['_id']?.toString(),
        'name': item['name'],
        'quantity': 1,
        'quantityValue': looseQuantity,
        'quantityLabel': getQuantityLabel(looseQuantity, item['unit']),
        'totalPrice': calculateLoosePrice(displayPrice, looseQuantity),
        'foodType': item['foodType'],
        'photos': photos,
        'unit': item['unit'] ?? "unit",
        'unitValue': item['unitValue'] ?? 1,
        'loose': true,
        'pricingType': "regular",
        'restaurantCountry': country,
        'currency': currency,
      };
    }

    return {
      'itemId': item['_id'],
      'name': item['name'],
      'quantity': quantity,
      'quantityValue': item['unitValue'] ?? 1,
      'quantityLabel': "${item['unitValue'] ?? 1} ${item['unit'] ?? "unit"}",
      'totalPrice': displayPrice * quantity,
      'unitPrice': displayPrice,
      'displayPrice': displayPrice,
      'foodType': item['foodType'],
      'photos': photos,
      'unit': item['unit'] ?? "unit",
      'unitValue': item['unitValue'] ?? 1,
      'loose': item['loose'] == true,
      'pricingType': "regular",
      'restaurantCountry': country,
      'currency': currency,
    };
  }

  Future<bool> addItemToCartInternal(Map<String, dynamic> item, double? looseQuantity) async {
    final businessId = item['businessId'] ?? item['restaurantId'] ?? item['supplierId'];
    final businessName = item['businessName'] ?? item['restaurantName'] ?? item['supplierName'] ?? "Store";
    final businessType = item['type'] ?? item['businessType'] ?? "restaurant";
    final carts = context.read<CartContext>().carts;
    final country = resolveCountryFromCartAtRender(item, carts);
    final cartItem = buildCartItem(item, quantity: 1, looseQuantity: looseQuantity);
    
    final cartCtx = context.read<CartContext>();
    final result = await cartCtx.addToCart(
      restaurantId: businessId?.toString(),
      restaurantName: businessName,
      items: [cartItem],
      serviceType: item['serviceType'] ?? "delivery",
      paymentModes: item['paymentModesAccepted'] ?? [],
      businessType: businessType,
      pincode: item['pinCode']?.toString() ?? "",
      country: country,
      itemDetails: item,
    );

    if (result['success'] == true) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Added to cart!")));
      return true;
    } else {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result['message'] ?? "Failed to add to cart")));
      return false;
    }
  }

  Future<bool> handleAddToCart(Map<String, dynamic> item, double? looseQuantity) async {
    // Note: User check would normally be here, but using existing logic
    if (item['inStock'] == false || item['stock'] == 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("This item is out of stock")));
      return false;
    }

    final newBusinessId = item['businessId'] ?? item['restaurantId'] ?? item['supplierId'];
    final newBusinessName = item['businessName'] ?? item['restaurantName'] ?? item['supplierName'] ?? "Store";
    final cartCtx = context.read<CartContext>();
    final existingCart = cartCtx.carts.isNotEmpty ? cartCtx.carts[0] : null;

    if (existingCart != null && (existingCart['items'] as List).isNotEmpty && existingCart['restaurantId'] != newBusinessId) {
      showCartConflictDialog(
        context, 
        existingStore: existingCart['restaurantName'] ?? "another store", 
        newStore: newBusinessName, 
        onConfirm: () async {
          await cartCtx.clearCart();
          await addItemToCartInternal(item, looseQuantity);
        }
      );
      return false;
    }

    final storeOpenStatus = isStoreOpenByTime(item['operatingHours']);
    if (storeOpenStatus == false) {
      showStoreClosedDialog(
        context, 
        storeName: newBusinessName, 
        onConfirm: () => addItemToCartInternal(item, looseQuantity)
      );
      return false;
    }

    return await addItemToCartInternal(item, looseQuantity);
  }

  Future<void> handleIncrement(Map<String, dynamic> item) async {
    final cartCtx = context.read<CartContext>();
    final itemId = item['_id'].toString();
    final currentQuantity = getItemQuantity(itemId);
    final newQuantity = currentQuantity + 1;
    final cartItemId = getCartItemIdForProduct(itemId);

    if (item['stock'] != null && newQuantity > (item['stock'] as int)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Only ${item['stock']} in stock")));
      return;
    }

    setState(() => updatingQuantity[itemId] = true);
    try {
      if (cartItemId != null && currentQuantity > 0) {
        await cartCtx.updateQuantity(cartItemId, newQuantity);
      } else {
        await addItemToCartInternal(item, null);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Failed to update quantity")));
    } finally {
      if (mounted) setState(() => updatingQuantity[itemId] = false);
    }
  }

  Future<void> handleDecrement(Map<String, dynamic> item) async {
    final cartCtx = context.read<CartContext>();
    final itemId = item['_id'].toString();
    final currentQuantity = getItemQuantity(itemId);
    final cartItemId = getCartItemIdForProduct(itemId);

    if (currentQuantity <= 0 || cartItemId == null) return;

    setState(() => updatingQuantity[itemId] = true);
    try {
      if (currentQuantity == 1) {
        await cartCtx.removeLineItem(cartItemId);
      } else {
        await cartCtx.updateQuantity(cartItemId, currentQuantity - 1);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Failed to update quantity")));
    } finally {
      if (mounted) setState(() => updatingQuantity[itemId] = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Watch contexts
    final cartCtx = context.watch<CartContext>();
    context.watch<WishlistContext>();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header + Filters
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("New Arrival", style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Colors.orange)),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.only(left: 12),
                    child: Row(
                      children: categoriesList.map((cat) {
                        final isActive = activeCategory == cat['value'];
                        return GestureDetector(
                          onTap: () => handleCategorySelect(cat['value']),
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
                )
              ],
            ),
          ),

          // Loading Skeleton
          if (loading && items.isEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 16.0),
              child: SizedBox(
                height: 400, // Increased from 370 to match content height
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const NeverScrollableScrollPhysics(),
                  child: Row(
                    children: List.generate(4, (index) => Container(
                      width: 115, height: 236, margin: const EdgeInsets.only(right: 12),
                      decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(18)),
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
                  const Text("No new arrivals found", style: TextStyle(fontSize: 12, color: Colors.grey)),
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
          if (items.isNotEmpty)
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
                    physics: const BouncingScrollPhysics(),
                    itemCount: (items.length / 2).ceil(),
                    itemBuilder: (context, index) {
                      final productIndex = index * 2;
                      final List<dynamic> carts = cartCtx.carts;
                      return Padding(
                        padding: const EdgeInsets.only(right: 12.0),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            MobileNewArrivalsProductCard(
                              item: items[productIndex], 
                              onAddToCart: handleAddToCart, 
                              onIncrement: handleIncrement, 
                              onDecrement: handleDecrement, 
                              checkIsInCart: checkIsInCart, 
                              getItemQuantity: getItemQuantity, 
                              isUpdating: (id) => updatingQuantity[id.toString()] ?? false,
                              isInWishlist: isInWishlist, 
                              toggleWishlist: toggleWishlist,
                              activeCategory: activeCategory,
                              carts: carts,
                            ),
                            const SizedBox(height: 12),
                            if (productIndex + 1 < items.length)
                              MobileNewArrivalsProductCard(
                                item: items[productIndex + 1], 
                                onAddToCart: handleAddToCart, 
                                onIncrement: handleIncrement, 
                                onDecrement: handleDecrement, 
                                checkIsInCart: checkIsInCart, 
                                getItemQuantity: getItemQuantity, 
                                isUpdating: (id) => updatingQuantity[id.toString()] ?? false,
                                isInWishlist: isInWishlist, 
                                toggleWishlist: toggleWishlist,
                                activeCategory: activeCategory,
                                carts: carts,
                              )
                            else
                              const SizedBox(height: 108, width: 115) // placeholder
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
            
          // View All Button
          if (!loading && error == null && items.isNotEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16.0),
                child: GestureDetector(
                  onTap: () {
                    Navigator.pushNamed(
                      context, 
                      MobileCollectionProductsPage.routeName,
                      arguments: {'type': 'new-arrivals'}
                    );
                  },
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Text("View All New Arrivals", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.orange)),
                      SizedBox(width: 4),
                      Icon(Icons.chevron_right, size: 16, color: Colors.orange),
                    ],
                  ),
                ),
              ),
            )
        ],
      ),
    );
  }

}
