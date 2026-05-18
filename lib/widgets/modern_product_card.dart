import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';
import '../utils/image_utils.dart';

class ModernProductCard extends StatelessWidget {
  final dynamic item;
  final VoidCallback onTap;
  final VoidCallback onAdd;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onToggleWishlist;
  final bool isInWishlist;
  final int quantity;
  final bool isUpdating;
  final String? businessType;

  const ModernProductCard({
    super.key,
    required this.item,
    required this.onTap,
    required this.onAdd,
    required this.onIncrement,
    required this.onDecrement,
    required this.onToggleWishlist,
    required this.isInWishlist,
    required this.quantity,
    this.isUpdating = false,
    this.businessType,
  });

  @override
  Widget build(BuildContext context) {
    final name = item['name'] ?? "";
    final storeName = item['businessName'] ?? item['restaurantName'] ?? item['supplierName'] ?? "Store";
    final price = item['salePrice'] ?? item['totalPrice'] ?? item['price'] ?? 0;
    final originalPrice = item['totalPrice'];
    final img = ImageUtils.extractImageUrl(item) ?? "";
    final isOOS = item['stock'] == 0 || item['inStock'] == false;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFF1F5F9), width: 1),
          boxShadow: const [
            BoxShadow(
              color: Color(0x08000000), // 0.03 alpha black
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        clipBehavior: Clip.hardEdge,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image Section
            SizedBox(
              height: 120,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ImageUtils.buildImage(
                    img,
                    fit: BoxFit.cover,
                    businessTypeFallback: businessType ?? item['businessType'],
                    categoryFallback: item['category'],
                  ),
                  if (isOOS)
                    Container(
                      color: Colors.white.withValues(alpha: 0.6),
                      child: const Center(
                        child: Text(
                          "OUT OF STOCK",
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.red,
                          ),
                        ),
                      ),
                    ),
                  
                  // Wishlist Button
                  Positioned(
                    top: 10,
                    right: 10,
                    child: GestureDetector(
                      onTap: onToggleWishlist,
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Color(0x1A000000), // 0.1 alpha black
                              blurRadius: 4,
                            ),
                          ],
                        ),
                        child: Icon(
                          isInWishlist ? Icons.favorite : Icons.favorite_border,
                          size: 14,
                          color: isInWishlist ? Colors.red : const Color(0xFF94A3B8),
                        ),
                      ),
                    ),
                  ),

                  // Add Button (Overlapping)
                  if (!isOOS)
                    Positioned(
                      bottom: 0,
                      right: 10,
                      child: _buildCartControl(),
                    ),

                  // Veg/Non-Veg Indicator
                  if (businessType?.toLowerCase() == 'restaurant' || businessType?.toLowerCase() == 'food')
                    Positioned(
                      top: 10,
                      left: 10,
                      child: _buildVegIndicator(),
                    ),
                ],
              ),
            ),

            // Info Section
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1E293B),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    storeName,
                    style: const TextStyle(
                      fontSize: 10,
                      color: Color(0xFF94A3B8),
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text(
                        "₹$price",
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      if (originalPrice != null && originalPrice.toString() != price.toString()) ...[
                        const SizedBox(width: 4),
                        Text(
                          "₹$originalPrice",
                          style: const TextStyle(
                            fontSize: 10,
                            color: Color(0xFF94A3B8),
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCartControl() {
    if (quantity > 0) {
      return Container(
        height: 36,
        decoration: BoxDecoration(
          color: const Color(0xFF2563EB),
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2563EB).withValues(alpha: 0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _cartActionIcon(LucideIcons.minus, onDecrement),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: isUpdating 
                ? const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : Text("$quantity", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
            ),
            _cartActionIcon(LucideIcons.plus, onIncrement),
          ],
        ),
      );
    }

    return GestureDetector(
      onTap: onAdd,
      child: Container(
        height: 36,
        width: 36,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFF2563EB), width: 2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: isUpdating 
          ? const Padding(padding: EdgeInsets.all(8.0), child: CircularProgressIndicator(strokeWidth: 2))
          : const Icon(LucideIcons.plus, size: 18, color: Color(0xFF2563EB)),
      ),
    );
  }

  Widget _cartActionIcon(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 28,
        alignment: Alignment.center,
        child: Icon(icon, size: 14, color: Colors.white),
      ),
    );
  }

  Widget _buildVegIndicator() {
    final foodTypeRaw = item['foodType'] ?? item['details']?['restaurant']?['foodType'] ?? item['veg'];
    final String foodType = (foodTypeRaw ?? "veg").toString().toLowerCase();
    
    // Check for boolean true/false as well
    bool isVeg = true;
    if (foodTypeRaw == false || foodTypeRaw == "false") {
      isVeg = false;
    } else {
      isVeg = foodType.contains("veg") && !foodType.contains("non");
    }
    
    final Color color = isVeg ? const Color(0xFF10B981) : const Color(0xFFEF4444);

    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: color, width: 1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Icon(
        Icons.circle,
        size: 10,
        color: color,
      ),
    );
  }
}
