import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../context/cart_context.dart';
import '../utils/image_utils.dart';

class MobileSavedForLaterPage extends StatefulWidget {
  static const routeName = '/account/saved-for-later';
  const MobileSavedForLaterPage({super.key});

  @override
  State<MobileSavedForLaterPage> createState() => _MobileSavedForLaterPageState();
}

class _MobileSavedForLaterPageState extends State<MobileSavedForLaterPage> {
  List<dynamic> savedItems = [];
  String? movingItemId;

  @override
  void initState() {
    super.initState();
    _loadSavedItems();
  }

  Future<void> _loadSavedItems() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonDecode(prefs.getString('savedItems') ?? "[]");
    
    // Filter out stale items missing restaurantId (saved before the fix)
    final valid = (raw as List).where((item) {
      final rId = item['restaurantId'] is Map ? item['restaurantId']['_id'] : item['restaurantId'] ?? item['businessId'];
      return rId != null;
    }).toList();

    if (valid.length != raw.length) {
      await prefs.setString('savedItems', jsonEncode(valid));
    }

    setState(() => savedItems = valid);
  }

  Future<void> _saveToStorage(List<dynamic> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('savedItems', jsonEncode(items));
  }

  Future<void> _moveToCart(Map<String, dynamic> item) async {
    final itemKey = (item['cartItemId'] ?? item['_id'] ?? item['itemId']).toString();
    final restaurantId = (item['restaurantId'] is Map ? item['restaurantId']['_id'] : item['restaurantId'] ?? item['businessId'])?.toString() ?? "";

    if (restaurantId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Cannot restore this item. Please add it again from the store.")));
      return;
    }

    setState(() => movingItemId = itemKey);

    try {
      final cartContext = Provider.of<CartContext>(context, listen: false);
      final restaurantName = item['restaurantName'] ?? "Store";
      final double unitPrice = (item['displayPrice'] ?? item['effectivePrice'] ?? item['unitPrice'] ?? item['totalPrice'] ?? 0.0).toDouble();

      final result = await cartContext.addToCart(
        restaurantId: restaurantId,
        restaurantName: restaurantName,
        items: [
          {
            "itemId": item['itemId'] ?? item['_id'],
            "name": item['name'],
            "quantity": (item['quantity'] ?? 1).toInt(),
            "totalPrice": unitPrice,
            "unitPrice": unitPrice,
            "displayPrice": unitPrice,
            "effectivePrice": unitPrice,
            "photos": item['photos'] ?? [],
            "businessType": item['businessType'],
            "category": item['category'],
            "loose": item['loose'] ?? false,
            "unit": item['unit'],
            "unitValue": item['unitValue'],
            "quantityLabel": item['quantityLabel'],
            "sellUnit": item['sellUnit'],
            "country": item['country'],
            "restaurantCountry": item['restaurantCountry'],
          }
        ],
        serviceType: item['serviceType'] ?? "delivery",
        paymentModes: (item['paymentModesAccepted'] as List?)?.cast<String>() ?? [],
        businessType: item['category'],
        pincode: item['restaurantPincode'],
        country: item['restaurantCountry'],
        itemDetails: item,
      );

      if (result['success'] == true) {
        final remaining = savedItems.where((s) {
          final sKey = (s['cartItemId'] ?? s['_id'] ?? s['itemId']).toString();
          return sKey != itemKey;
        }).toList();
        
        setState(() => savedItems = remaining);
        await _saveToStorage(remaining);
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Moved to cart!")));
          Navigator.pushReplacementNamed(context, '/checkout');
        }
      } else {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result['error'] ?? "Failed to move to cart")));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Failed to move to cart")));
    } finally {
      if (mounted) setState(() => movingItemId = null);
    }
  }

  void _removeItem(Map<String, dynamic> item) {
    final itemKey = (item['cartItemId'] ?? item['_id'] ?? item['itemId']).toString();
    final remaining = savedItems.where((s) {
      final sKey = (s['cartItemId'] ?? s['_id'] ?? s['itemId']).toString();
      return sKey != itemKey;
    }).toList();

    setState(() => savedItems = remaining);
    _saveToStorage(remaining);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Removed from saved items")));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(12.0),
          child: InkWell(
            onTap: () => Navigator.pop(context),
            child: Container(
              decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(12)),
              child: const Icon(Icons.chevron_left, size: 24, color: Colors.black),
            ),
          ),
        ),
        title: Row(
          children: [
            const Icon(LucideIcons.bookmark, size: 20, color: Colors.orange),
            const SizedBox(width: 8),
            const Text("Saved for Later", style: TextStyle(color: Color(0xFF0F172A), fontSize: 17, fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [
          if (savedItems.isNotEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Text("${savedItems.length} item${savedItems.length != 1 ? "s" : ""}", style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12, fontWeight: FontWeight.w500)),
              ),
            ),
        ],
      ),
      body: savedItems.isEmpty ? _buildEmptyState() : _buildGrid(),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 64, height: 64,
            decoration: const BoxDecoration(color: Color(0xFFFFF7ED), shape: BoxShape.circle),
            child: const Icon(LucideIcons.bookmark, size: 32, color: Color(0xFFFDBA74)),
          ),
          const SizedBox(height: 16),
          const Text("No saved items", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E293B))),
          const SizedBox(height: 8),
          const Text("Items you save for later from your cart will appear here", textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF64748B), fontSize: 14)),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => Navigator.pushReplacementNamed(context, '/categories'),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: const Text("Start Shopping", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildGrid() {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 0.7),
      itemCount: savedItems.length,
      itemBuilder: (context, index) {
        final item = savedItems[index] as Map<String, dynamic>;
        final itemKey = (item['cartItemId'] ?? item['_id'] ?? item['itemId']).toString();
        final isMoving = movingItemId == itemKey;

        final photo = item['photos'] is List && (item['photos'] as List).isNotEmpty ? (item['photos'][0] is Map ? item['photos'][0]['url'] : item['photos'][0]) : "";
        final double price = (item['displayPrice'] ?? item['effectivePrice'] ?? item['unitPrice'] ?? item['totalPrice'] ?? 0.0).toDouble();
        final currency = item['currency'] == "USD" ? "\$" : "₹";

        return Container(
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFEEF1F6)), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 16)]),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image Section
              Stack(
                children: [
                  Container(
                    height: 140, width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: const BoxDecoration(color: Color(0xFFFBFCFE)),
                    child: ImageUtils.buildImage(photo.toString(), fit: BoxFit.contain),
                  ),
                  Positioned(
                    top: 8, right: 8,
                    child: InkWell(
                      onTap: () => _removeItem(item),
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.9), shape: BoxShape.circle, border: Border.all(color: Colors.grey.shade100)),
                        child: const Icon(Icons.close, size: 14, color: Color(0xFF64748B)),
                      ),
                    ),
                  ),
                ],
              ),
              // Info Section
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item['name'] ?? "", maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: Color(0xFF0F172A), height: 1.3)),
                      const Spacer(),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.only(bottom: 8),
                        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFECE6DA), style: BorderStyle.solid))),
                        child: Text("$currency${price.toStringAsFixed(2)}", style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                      ),
                      const SizedBox(height: 6),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: isMoving ? null : () => _moveToCart(item),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFDF5F2),
                            foregroundColor: Colors.orange,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Color(0xFFFFECD1))),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (isMoving)
                                const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.orange))
                              else ...[
                                const Icon(LucideIcons.shoppingCart, size: 13),
                                const SizedBox(width: 6),
                                const Text("MOVE TO CART", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
