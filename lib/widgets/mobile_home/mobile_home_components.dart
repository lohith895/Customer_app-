import 'package:flutter/material.dart';
import 'dart:async';
import '../../utils/image_utils.dart';

// ── Type metadata ──────────────────────────────────────────────────────────
const Map<String, Map<String, dynamic>> typeMeta = {
  "grocery": {
    "label": "Grocery",
    "path": "/products/category?category=grocery",
    "accent": [Color(0xFF10B981), Color(0xFF84CC16)], // emerald to lime
    "soft": Color(0xFFECFDF5),
    "color": Color(0xFF059669),
    "dot": Color(0xFF10B981),
  },
  "pharmacy": {
    "label": "Medicine",
    "path": "/products/category?category=pharmacy",
    "accent": [Color(0xFF0EA5E9), Color(0xFF22D3EE)], // sky to cyan
    "soft": Color(0xFFF0F9FF),
    "color": Color(0xFF0284C7),
    "dot": Color(0xFF0EA5E9),
  },
  "restaurant": {
    "label": "Food",
    "path": "/products/category?category=restaurant",
    "accent": [Color(0xFFF97316), Color(0xFFFBBF24)], // orange to amber
    "soft": Color(0xFFFFF7ED),
    "color": Color(0xFFD97706),
    "dot": Color(0xFFF97316),
  },
  "cloth": {
    "label": "Fashion",
    "path": "/products/category?category=cloth",
    "accent": [Color(0xFFD946EF), Color(0xFFF472B6)], // fuchsia to pink
    "soft": Color(0xFFFDF2F8),
    "color": Color(0xFFC026D3),
    "dot": Color(0xFFD946EF),
  },
};

String normalizeBusinessType(dynamic value) {
  final type = value?.toString().trim().toLowerCase() ?? "";
  if (type.isEmpty) return "";
  if (["restaurant", "food", "foods", "hotel", "hotels", "cafe", "cafes"].contains(type)) return "restaurant";
  if (["pharmacy", "medicine", "medicines", "medical", "medicals"].contains(type)) return "pharmacy";
  if (["grocery", "groceries", "kirana"].contains(type)) return "grocery";
  if (["cloth", "clothing", "fashion", "apparel"].contains(type)) return "cloth";
  return type;
}

String getProductImage(Map<String, dynamic>? product, String? businessType) {
  if (product == null) return '';
  return product['imageUrl'] ?? 
         product['image'] ?? 
         (product['photos'] != null && product['photos'].isNotEmpty ? product['photos'][0] : null) ?? 
         "";
}

dynamic getProductPrice(Map<String, dynamic>? product) {
  return product?['sellingPrice'] ?? product?['price'] ?? product?['mrp'] ?? product?['discountedPrice'];
}

// ── Sub-components ─────────────────────────────────────────────────────────

class SectionHeader extends StatelessWidget {
  final String title;
  const SectionHeader({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.bold,
          color: Color(0xFF0F172A),
        ),
      ),
    );
  }
}

class ShimmerBox extends StatelessWidget {
  final double width;
  final double height;
  final double borderRadius;

  const ShimmerBox({super.key, required this.width, required this.height, this.borderRadius = 8});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.grey.shade200,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }
}

class StoreSkeleton extends StatelessWidget {
  const StoreSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 158,
      margin: const EdgeInsets.only(right: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF1F5F9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ShimmerBox(width: 158, height: 104, borderRadius: 16),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                ShimmerBox(width: 80, height: 12),
                SizedBox(height: 8),
                ShimmerBox(width: 50, height: 10),
                SizedBox(height: 8),
                ShimmerBox(width: 60, height: 10),
              ],
            ),
          )
        ],
      ),
    );
  }
}

class ProductSkeleton extends StatelessWidget {
  const ProductSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 110,
      margin: const EdgeInsets.only(right: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          ShimmerBox(width: 110, height: 100, borderRadius: 16),
          SizedBox(height: 8),
          ShimmerBox(width: 88, height: 10),
          SizedBox(height: 4),
          ShimmerBox(width: 60, height: 10),
        ],
      ),
    );
  }
}

// ── Store Card ──────────────────────────────────────────────────────────────
class StoreCard extends StatelessWidget {
  final Map<String, dynamic> store;
  final Function(Map<String, dynamic>) onClick;

  const StoreCard({super.key, required this.store, required this.onClick});

  @override
  Widget build(BuildContext context) {
    final type = normalizeBusinessType(store['type']);
    final img = store['imageUrl'] ?? "";
    final meta = typeMeta[type] ?? typeMeta['restaurant']!;
    final isOnline = store['online'] == true;

    return GestureDetector(
      onTap: () => onClick(store),
      child: Container(
        width: 158,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFF1F5F9)),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 4, offset: const Offset(0, 2))],
        ),
        clipBehavior: Clip.hardEdge,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 104,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ImageUtils.buildImage(
                    img,
                    fit: BoxFit.cover,
                    color: isOnline ? null : Colors.grey,
                    colorBlendMode: isOnline ? null : BlendMode.saturation,
                  ),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [Colors.black.withValues(alpha: 0.6), Colors.transparent],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: meta['accent']),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        meta['label'],
                        style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: isOnline ? Colors.green : Colors.grey.shade400,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        isOnline ? "Open" : "Closed",
                        style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 8,
                    left: 8,
                    right: 8,
                    child: Text(
                      store['name'] ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white),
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
                  if (store['distance'] != null)
                    Text("${store['distance']} km away", style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                  const SizedBox(height: 4),
                  if (store['operatingHours'] != null && store['operatingHours']['openTime'] != null)
                    Text("${store['operatingHours']['openTime']} - ${store['operatingHours']['closeTime']}",
                        style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8)))
                  else
                    const Text("Tap to explore", style: TextStyle(fontSize: 10, color: Color(0xFF94A3B8))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Product Card ──────────────────────────────────────────────────────────
class ProductCard extends StatelessWidget {
  final Map<String, dynamic> product;
  final String businessType;
  final VoidCallback onClick;

  const ProductCard({super.key, required this.product, required this.businessType, required this.onClick});

  @override
  Widget build(BuildContext context) {
    final price = getProductPrice(product);
    final img = getProductImage(product, businessType);
    final name = product['name'] ?? 'Item';

    return GestureDetector(
      onTap: onClick,
      child: Container(
        width: 110,
        margin: const EdgeInsets.only(right: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 100,
              width: 110,
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(16),
              ),
              clipBehavior: Clip.hardEdge,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ImageUtils.buildImage(img, fit: BoxFit.cover),
                  if (product['discount'] != null)
                    Positioned(
                      left: 6,
                      top: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.orange,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          "${product['discount']}% off",
                          style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Text(
              name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF1E293B), height: 1.3),
            ),
            const SizedBox(height: 4),
            if (price != null)
              Row(
                children: [
                  Text("₹$price", style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFFEA580C))),
                  if (product['mrp'] != null && product['mrp'] != price) ...[
                    const SizedBox(width: 4),
                    Text("₹${product['mrp']}",
                        style: const TextStyle(fontSize: 9, decoration: TextDecoration.lineThrough, color: Color(0xFF94A3B8))),
                  ]
                ],
              )
            else
              const Text("View product", style: TextStyle(fontSize: 10, color: Color(0xFF94A3B8))),
          ],
        ),
      ),
    );
  }
}

// ── Coupon Card ─────────────────────────────────────────────────────────────
class CouponCard extends StatelessWidget {
  final Map<String, dynamic> coupon;
  final VoidCallback onClick;

  const CouponCard({super.key, required this.coupon, required this.onClick});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onClick,
      child: Container(
        width: 120,
        margin: const EdgeInsets.only(right: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFEEFBF4),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFD1FAE5)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              height: 28,
              width: 28,
              decoration: const BoxDecoration(color: Color(0xFF10B981), shape: BoxShape.circle),
              child: const Center(
                child: Text("%", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Colors.white)),
              ),
            ),
            Text(
              coupon['eyebrow'] ?? '',
              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.2, color: Color(0xFF475569)),
            ),
            const SizedBox(height: 4),
            Text(
              coupon['value'] ?? '',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
            ),
            const SizedBox(height: 8),
            Text(
              coupon['subtitle'] ?? '',
              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
            ),
            if (coupon['code'] != null)
              Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFA7F3D0)),
                ),
                child: Text(
                  coupon['code'],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 0.8, color: Color(0xFF047857)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ── Promo Banner ────────────────────────────────────────────────────────────
class PromoBanner extends StatelessWidget {
  final Map<String, dynamic> banner;
  final VoidCallback onClick;

  const PromoBanner({super.key, required this.banner, required this.onClick});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onClick,
      child: Container(
        height: 200,
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 8, offset: const Offset(0, 4))],
        ),
        clipBehavior: Clip.hardEdge,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ImageUtils.buildImage(banner['image'] ?? '', fit: BoxFit.fill),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [Colors.black.withValues(alpha: 0.65), Colors.black.withValues(alpha: 0.2), Colors.transparent],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (banner['badge'] != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        banner['badge'],
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.orange.shade700),
                      ),
                    ),
                  SizedBox(
                    width: MediaQuery.of(context).size.width * 0.65,
                    child: Text(
                      banner['title'] ?? '',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, height: 1.2, color: Colors.white),
                    ),
                  ),
                  if (banner['subtitle'] != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4.0),
                      child: SizedBox(
                        width: MediaQuery.of(context).size.width * 0.70,
                        child: Text(
                          banner['subtitle'],
                          style: TextStyle(fontSize: 11, height: 1.4, color: Colors.white.withValues(alpha: 0.85)),
                        ),
                      ),
                    ),
                  Container(
                    margin: const EdgeInsets.only(top: 12),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(color: Colors.orange, borderRadius: BorderRadius.circular(24)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Text("Shop now", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white)),
                        SizedBox(width: 4),
                        Icon(Icons.chevron_right, size: 12, color: Colors.white),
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

// ── Hero Carousel ────────────────────────────────────────────────────────────
class MobileHeroCarousel extends StatefulWidget {
  final List<Map<String, dynamic>> banners;
  final Function(Map<String, dynamic>) onBannerClick;

  const MobileHeroCarousel({super.key, required this.banners, required this.onBannerClick});

  @override
  State<MobileHeroCarousel> createState() => _MobileHeroCarouselState();
}

class _MobileHeroCarouselState extends State<MobileHeroCarousel> {
  int activeIndex = 0;
  final PageController _pageController = PageController();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.banners.length > 1) {
      _timer = Timer.periodic(const Duration(milliseconds: 4500), (timer) {
        if (_pageController.hasClients) {
          int next = (activeIndex + 1) % widget.banners.length;
          _pageController.animateToPage(next, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
        }
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.banners.isEmpty) {
      return const ShimmerBox(width: double.infinity, height: 180, borderRadius: 24);
    }
    return Column(
      children: [
        SizedBox(
          height: 200,
          child: PageView.builder(
            controller: _pageController,
            onPageChanged: (idx) => setState(() => activeIndex = idx),
            itemCount: widget.banners.length,
            itemBuilder: (context, index) {
              return PromoBanner(banner: widget.banners[index], onClick: () => widget.onBannerClick(widget.banners[index]));
            },
          ),
        ),
        if (widget.banners.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(widget.banners.length, (index) {
                bool isActive = index == activeIndex;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  height: 6,
                  width: isActive ? 24 : 8,
                  decoration: BoxDecoration(
                    color: isActive ? Colors.orange : const Color(0xFFFFD8A8),
                    borderRadius: BorderRadius.circular(3),
                  ),
                );
              }),
            ),
          )
      ],
    );
  }
}
